import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logbook/core/utils/lookup_sanitizer.dart';
import 'package:logbook/data/services/backup_service.dart';
import 'package:logbook/data/services/catalog_loader_service.dart';
import 'package:logbook/data/services/database_service.dart';
import 'package:logbook/data/services/pdf_export_service.dart';
import 'package:logbook/data/services/photo_service.dart';
import 'package:logbook/domain/models/followup_models.dart';
import 'package:logbook/firebase_options.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late DatabaseService dbService;
  late PhotoService photoService;
  late BackupService backupService;

  setUp(() async {
    DatabaseService.ensureFfiInitialized();
    tempDir = Directory.systemTemp.createTempSync('stamp_sec_test_');
    dbService = DatabaseService(
      customPath: p.join(tempDir.path, 'sec_test.db'),
    );
    photoService = PhotoService(customBaseDir: tempDir.path);
    backupService = BackupService(dbService, photoService);
    await dbService.database;
  });

  tearDown(() async {
    await dbService.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Uint8List buildZipBytes({
    required Map<String, dynamic> jsonPayload,
    Map<String, List<int>> extraFiles = const {},
  }) {
    final archive = Archive();
    final jsonBytes = utf8.encode(jsonEncode(jsonPayload));
    archive.addFile(
      ArchiveFile('backup_data.json', jsonBytes.length, jsonBytes),
    );
    for (final entry in extraFiles.entries) {
      archive.addFile(
        ArchiveFile(entry.key, entry.value.length, entry.value),
      );
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  group('BackupService security hardening', () {
    test('rejects Zip Slip path traversal in photos/', () async {
      final zipBytes = buildZipBytes(
        jsonPayload: {'backup_version': 2},
        extraFiles: {
          'photos/../../evil.jpg': [0xFF, 0xD8, 0xFF, 0xD9],
        },
      );

      await expectLater(
        backupService.restoreFromBackupBytes(zipBytes),
        throwsA(isA<FormatException>()),
      );
      expect(File(p.join(tempDir.path, 'evil.jpg')).existsSync(), isFalse);
    });

    test('rejects disallowed non-image file extensions under photos/', () async {
      final zipBytes = buildZipBytes(
        jsonPayload: {'backup_version': 2},
        extraFiles: {
          'photos/evil.db': [1, 2, 3, 4],
        },
      );

      await expectLater(
        backupService.restoreFromBackupBytes(zipBytes),
        throwsA(isA<FormatException>()),
      );
    });

    test('sanitizes injected host file paths in entry_photos and photos tables',
        () async {
      final zipBytes = buildZipBytes(
        jsonPayload: {
          'backup_version': 2,
          'entry_photos': [
            {
              'id': 'ep1',
              'entry_id': 'e1',
              'extra_task_id': null,
              'dosya_yolu': '/etc/passwd',
              'zip_file_name': 'missing.jpg',
              'sira': 1,
            },
          ],
          'photos': [
            {
              'id': 'p1',
              'owner_type': 'entry',
              'owner_id': 'e1',
              'path': 'C:\\Windows\\System32\\cmd.exe',
              'zip_file_name': 'missing.jpg',
              'sira': 1,
              'from_scan': 0,
            },
          ],
        },
      );

      await backupService.restoreFromBackupBytes(zipBytes);
      final db = await dbService.database;
      final epRows = await db.query('entry_photos');
      final photoRows = await db.query('photos');
      expect(epRows.single['dosya_yolu'], equals(''));
      expect(photoRows.single['path'], equals(''));
    });

    test('rejects archive exceeding maxEntryCount', () async {
      final archive = Archive();
      final jsonBytes = utf8.encode(jsonEncode({'backup_version': 2}));
      archive.addFile(
        ArchiveFile('backup_data.json', jsonBytes.length, jsonBytes),
      );
      for (var i = 0; i < BackupService.maxEntryCount + 5; i++) {
        archive.addFile(ArchiveFile('photos/f_$i.jpg', 1, [1]));
      }
      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));

      await expectLater(
        backupService.restoreFromBackupBytes(zipBytes),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('PhotoService path containment', () {
    test('refuses to delete files outside task_card_photos directory', () async {
      final outsideFile = File(p.join(tempDir.path, 'important.txt'))
        ..writeAsStringSync('keep');
      await photoService.deletePhotoFile(outsideFile.path);
      expect(outsideFile.existsSync(), isTrue);

      final insideRes = await photoService.savePrecompressedBytes(
        Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
        customFileName: 'inside_test.jpg',
      );
      expect(File(insideRes.savedPath).existsSync(), isTrue);
      await photoService.deletePhotoFile(insideRes.savedPath);
      expect(File(insideRes.savedPath).existsSync(), isFalse);
    });
  });

  group('Firebase options & catalog/sanitizer/PDF checks', () {
    test('DefaultFirebaseOptions exposes configured Android/iOS and rejects placeholders', () {
      final androidOpts =
          DefaultFirebaseOptions.optionsForPlatform(TargetPlatform.android);
      expect(androidOpts, isNotNull);
      expect(androidOpts!.projectId, equals('slot-ddea5'));

      final iosOpts =
          DefaultFirebaseOptions.optionsForPlatform(TargetPlatform.iOS);
      expect(iosOpts, isNotNull);
      expect(iosOpts!.projectId, equals('slot-ddea5'));
      expect(iosOpts.iosBundleId, equals('app.stamplogbook'));

      expect(
        DefaultFirebaseOptions.isPlaceholderOptions(
          const FirebaseOptions(
            apiKey: 'REPLACE_WITH_FLUTTERFIRE_CONFIGURE',
            appId: '1',
            messagingSenderId: '1',
            projectId: 'p',
          ),
        ),
        isTrue,
      );
      expect(
        DefaultFirebaseOptions.isPlaceholderOptions(
          const FirebaseOptions(
            apiKey: '',
            appId: '1',
            messagingSenderId: '1',
            projectId: 'p',
          ),
        ),
        isTrue,
      );
    });

    test('CatalogLoaderService fast-path preserves B1 v2 catalog across reloads',
        () async {
      final loader = CatalogLoaderService(dbService);
      await loader.ensureCatalogsLoaded();
      await loader.ensureCatalogsLoaded();

      final db = await dbService.database;
      final b1Tasks = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM tasks WHERE catalog = ?',
        ['B1'],
      );
      final ataCount = await db.rawQuery(
        'SELECT COUNT(*) AS cnt FROM ata_chapters',
      );
      expect((b1Tasks.first['cnt'] as int?) ?? 0, equals(465));
      expect((ataCount.first['cnt'] as int?) ?? 0, greaterThanOrEqualTo(40));
    });

    test('LookupSanitizer validates supervisor names linearly without ReDoS', () {
      expect(LookupSanitizer.sanitizeSupervisorName('Chapter Name'), isNull);
      expect(LookupSanitizer.sanitizeSupervisorName('ATA: 32'), isNull);
      expect(LookupSanitizer.sanitizeSupervisorName('11.11.2026'), isNull);
      expect(
        LookupSanitizer.sanitizeSupervisorName('1234567890' * 5),
        isNull,
      );
      expect(
        LookupSanitizer.sanitizeSupervisorName('  Ahmet   Yılmaz  '),
        equals('Ahmet Yılmaz'),
      );
    });

    test('PdfExportService renders Turkish glyphs using Apache-2.0 Roboto font',
        () async {
      final pdfService = PdfExportService();
      final fontBytes =
          File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync();
      final note = FollowUpNoteModel(
        id: 'n1',
        title: 'Çözüm Notu: Yağ Kaçağı Şüpheli Bölge',
        type: FollowUpNoteType.fault,
        status: FollowUpStatus.open,
        occurredDate: DateTime(2026, 11, 20),
        ataChapter: '21',
        aircraftType: 'A320',
        registration: 'TC-JNA',
        station: 'IST',
        faultMessages: const ['AIR PACK 1 FAULT'],
        symptom: 'ĞÜŞİÖÇ ğüşiöç sıcaklık dalgalanması',
        cause: 'Valf contası aşınması',
        solution: 'Conta değiştirildi, test başarılı',
        references: const [],
        parts: const [],
        tags: const [],
        photos: const [],
        timeline: const [],
        links: const [],
        createdAt: DateTime(2026, 11, 20),
        updatedAt: DateTime(2026, 11, 20),
      );

      final res = await pdfService.exportFollowUpNotePdf(
        note: note,
        fontBytes: fontBytes,
      );
      expect(res.bytes.length, greaterThan(1000));
      expect(res.totalPages, equals(1));
    });
  });
}
