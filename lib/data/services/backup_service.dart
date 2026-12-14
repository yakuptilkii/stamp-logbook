import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../core/utils/date_formatter.dart';
import 'database_service.dart';
import 'photo_service.dart';

class BackupService {
  static const int maxArchiveBytes = 250 * 1024 * 1024;
  static const int maxEntryCount = 5000;
  static const int maxSinglePhotoBytes = 25 * 1024 * 1024;
  static const int maxBackupJsonBytes = 20 * 1024 * 1024;
  static const int maxTotalExtractedBytes = 300 * 1024 * 1024;

  static const Set<String> _allowedPhotoExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  static const Map<String, Set<String>> _tableColumns = {
    'logbooks': {'id', 'catalog', 'olusturma', 'aktif_mi'},
    'supervisors': {'id', 'ad_soyad', 'son_kullanim'},
    'entries': {
      'id',
      'logbook_id',
      'task_id',
      'tarih',
      'location',
      'ac_type',
      'registration',
      'kayit_ref',
      'supervisor_id',
      'bakim_tipi',
      'sure_saat',
      'aktif_mi',
      'olusturma',
      'guncelleme',
    },
    'extra_tasks': {
      'id',
      'logbook_id',
      'chapter_no',
      'aciklama',
      'tarih',
      'location',
      'ac_type',
      'registration',
      'kayit_ref',
      'supervisor_id',
      'bakim_tipi',
      'sure_saat',
      'is_tipi',
      'sira',
      'olusturma',
      'guncelleme',
    },
    'entry_photos': {'id', 'entry_id', 'extra_task_id', 'dosya_yolu', 'sira'},
    'photos': {'id', 'owner_type', 'owner_id', 'path', 'sira', 'from_scan'},
    'experience_items': {
      'id',
      'ata_chapter',
      'description',
      'date',
      'ac_type',
      'registration',
      'supervisor_id',
      'location',
      'record_ref',
      'duration_h',
      'maintenance_type',
      'note',
      'source',
      'logbook_entry_id',
      'logbook_extra_id',
      'scan_fields',
      'created_at',
      'updated_at',
    },
    'followup_notes': {
      'id',
      'title',
      'note_type',
      'status',
      'date',
      'ata_chapter',
      'ac_type',
      'registration',
      'station',
      'fault_messages_json',
      'symptom',
      'cause',
      'solution',
      'references_json',
      'parts_json',
      'tags_json',
      'follow_up_date',
      'is_pinned',
      'search_text_norm',
      'search_codes_norm',
      'created_at',
      'updated_at',
    },
    'followup_timeline': {
      'id',
      'note_id',
      'date',
      'message',
      'status_after',
    },
    'followup_links': {
      'id',
      'note_id',
      'target_type',
      'target_id',
      'target_label',
    },
    'followup_saved_filters': {'id', 'name', 'filter_json', 'sira'},
    'profile': {
      'id',
      'ad_soyad',
      'dogum_tarihi',
      'lisans_no',
      'lisans_kategorisi',
    },
    'training_info': {
      'logbook_id',
      'kurulus',
      'onay_no',
      'location',
      'baslangic_tarihi',
      'bitis_tarihi',
    },
    'lookups': {'id', 'tur', 'deger', 'son_kullanim'},
    'app_settings': {'key', 'value'},
  };

  final DatabaseService _databaseService;
  final PhotoService _photoService;

  BackupService(this._databaseService, this._photoService);

  static Map<String, dynamic> _filterColumns(
    Map<dynamic, dynamic> raw,
    String table,
  ) {
    final allowed = _tableColumns[table]!;
    final filtered = <String, dynamic>{};
    for (final entry in raw.entries) {
      final key = entry.key?.toString();
      if (key != null && allowed.contains(key)) {
        filtered[key] = entry.value;
      }
    }
    return filtered;
  }

  static bool _isSafePhotoArchiveName(String entryName) {
    if (!entryName.startsWith('photos/')) return false;
    final sub = entryName.substring('photos/'.length);
    if (sub.isEmpty ||
        sub.contains('/') ||
        sub.contains('\\') ||
        sub.contains('..') ||
        sub.contains('\x00') ||
        sub == '.' ||
        sub == '..') {
      return false;
    }
    final ext = p.extension(sub).toLowerCase();
    return _allowedPhotoExtensions.contains(ext);
  }

  /// Creates a `.zip` backup containing `backup_data.json` (Logbook + Experience)
  /// and optionally all photos (Section 7.4 & 8.11).
  Future<File> createBackupZip({
    bool includePhotos = true,
    Directory? outputDir,
  }) async {
    final db = await _databaseService.database;
    final photosDir = await _photoService.getPhotosDir();
    final canonPhotosDir = p.canonicalize(photosDir.path);

    final logbooks = await db.query('logbooks');
    final supervisors = await db.query('supervisors');
    final entries = await db.query('entries');
    final extraTasks = await db.query('extra_tasks');
    final entryPhotos = await db.query('entry_photos');
    final photos = await db.query('photos');
    final experienceItems = await db.query('experience_items');
    final followUpNotes = await db.query('followup_notes');
    final followUpTimeline = await db.query('followup_timeline');
    final followUpLinks = await db.query('followup_links');
    final followUpSavedFilters = await db.query('followup_saved_filters');
    final profile = await db.query('profile');
    final trainingInfo = await db.query('training_info');
    final lookups = await db.query('lookups');
    final settings = await db.query('app_settings');

    final photoPayloads = <({String archiveName, Uint8List bytes})>[];
    final addedPhotoFiles = <String>{};

    Future<void> tryCollectPhoto(String rawPath, String fileName) async {
      if (!includePhotos || fileName.isEmpty || addedPhotoFiles.contains(fileName)) {
        return;
      }
      final canonFile = p.canonicalize(rawPath);
      if (!p.isWithin(canonPhotosDir, canonFile)) {
        return;
      }
      final f = File(canonFile);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        photoPayloads.add((archiveName: 'photos/$fileName', bytes: bytes));
        addedPhotoFiles.add(fileName);
      }
    }

    final entryPhotoPayload = <Map<String, dynamic>>[];
    for (final row in entryPhotos) {
      final filePath = row['dosya_yolu'] as String? ?? '';
      final fileName = p.basename(filePath);
      final mapCopy = Map<String, dynamic>.from(row);
      mapCopy['zip_file_name'] = fileName;
      entryPhotoPayload.add(mapCopy);
      await tryCollectPhoto(filePath, fileName);
    }

    final unifiedPhotoPayload = <Map<String, dynamic>>[];
    for (final row in photos) {
      final filePath = row['path'] as String? ?? '';
      final fileName = p.basename(filePath);
      final mapCopy = Map<String, dynamic>.from(row);
      mapCopy['zip_file_name'] = fileName;
      unifiedPhotoPayload.add(mapCopy);
      await tryCollectPhoto(filePath, fileName);
    }

    final now = DateTime.now();
    final backupJsonMap = <String, dynamic>{
      'backup_version': 2,
      'created_at': now.toIso8601String(),
      'include_photos': includePhotos,
      'logbooks': logbooks,
      'supervisors': supervisors,
      'entries': entries,
      'extra_tasks': extraTasks,
      'entry_photos': entryPhotoPayload,
      'photos': unifiedPhotoPayload,
      'experience_items': experienceItems,
      'followup_notes': followUpNotes,
      'followup_timeline': followUpTimeline,
      'followup_links': followUpLinks,
      'followup_saved_filters': followUpSavedFilters,
      'profile': profile,
      'training_info': trainingInfo,
      'lookups': lookups,
      'app_settings': settings,
    };

    final zipBytes = await Isolate.run(() {
      final archive = Archive();
      for (final item in photoPayloads) {
        archive.addFile(
          ArchiveFile(item.archiveName, item.bytes.length, item.bytes),
        );
      }
      final jsonBytes = utf8.encode(
        const JsonEncoder.withIndent('  ').convert(backupJsonMap),
      );
      archive.addFile(
        ArchiveFile('backup_data.json', jsonBytes.length, jsonBytes),
      );
      return Uint8List.fromList(ZipEncoder().encode(archive));
    });

    final targetDir = outputDir ?? await getApplicationDocumentsDirectory();
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }

    final stamp = DateFormatter.toFileStamp(now);
    final zipFile = File(p.join(targetDir.path, 'STAMP_Backup_$stamp.zip'));
    await zipFile.writeAsBytes(zipBytes, flush: true);

    await db.insert(
      'app_settings',
      {
        'key': 'last_backup_date',
        'value': now.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    return zipFile;
  }

  /// Section 7.4: Restores both v1 and v2 `.zip` backups seamlessly.
  Future<void> restoreFromBackupBytes(Uint8List zipBytes) async {
    if (zipBytes.isEmpty) {
      throw const FormatException('Yedek dosyası boş.');
    }
    if (zipBytes.length > maxArchiveBytes) {
      throw const FormatException(
        'Yedek dosyası izin verilen maksimum boyutu (250 MB) aşıyor.',
      );
    }

    final decodedBundle = await Isolate.run(() {
      final archive = ZipDecoder().decodeBytes(zipBytes);
      if (archive.files.length > maxEntryCount) {
        throw const FormatException(
          'Yedek arşivindeki dosya sayısı güvenli sınırı aşıyor.',
        );
      }

      final jsonFile = archive.findFile('backup_data.json');
      if (jsonFile == null) {
        throw const FormatException(
          'Geçersiz yedek dosyası: backup_data.json bulunamadı.',
        );
      }
      if (jsonFile.size > maxBackupJsonBytes) {
        throw const FormatException(
          'backup_data.json boyutu güvenli sınırı (20 MB) aşıyor.',
        );
      }

      final jsonRawBytes = jsonFile.content as List<int>;
      if (jsonRawBytes.length > maxBackupJsonBytes) {
        throw const FormatException(
          'backup_data.json boyutu güvenli sınırı (20 MB) aşıyor.',
        );
      }

      var totalExtracted = jsonRawBytes.length;
      if (totalExtracted > maxTotalExtractedBytes) {
        throw const FormatException('Arşiv boyutu güvenli sınırı aşıyor.');
      }

      final Object? parsedJson = json.decode(utf8.decode(jsonRawBytes));
      if (parsedJson is! Map) {
        throw const FormatException('backup_data.json kök nesnesi geçersiz.');
      }
      final data = Map<String, dynamic>.from(parsedJson);

      final extractedPhotos = <({String fileName, Uint8List bytes})>[];
      for (final file in archive.files) {
        if (!file.isFile || file.name == 'backup_data.json') continue;
        if (!file.name.startsWith('photos/')) continue;

        if (!_isSafePhotoArchiveName(file.name)) {
          throw FormatException(
            'Güvenli olmayan yedek dosya yolu reddedildi: ${file.name}',
          );
        }
        if (file.size > maxSinglePhotoBytes) {
          throw const FormatException(
            'Yedek içindeki bir görsel dosyası izin verilen boyutu (25 MB) aşıyor.',
          );
        }

        final content = file.content as List<int>;
        if (content.length > maxSinglePhotoBytes) {
          throw const FormatException(
            'Yedek içindeki bir görsel dosyası izin verilen boyutu (25 MB) aşıyor.',
          );
        }
        totalExtracted += content.length;
        if (totalExtracted > maxTotalExtractedBytes) {
          throw const FormatException(
            'Açılan toplam yedek boyutu güvenli sınırı (300 MB) aşıyor.',
          );
        }

        final safeName = p.basename(file.name);
        extractedPhotos.add((
          fileName: safeName,
          bytes: Uint8List.fromList(content),
        ));
      }

      return (data: data, photos: extractedPhotos);
    });

    final data = decodedBundle.data;
    final photosDir = await _photoService.getPhotosDir();
    final canonPhotosDir = p.canonicalize(photosDir.path);
    final restoredPhotoPathsByZipName = <String, String>{};

    for (final photo in decodedBundle.photos) {
      final destPath = p.canonicalize(p.join(canonPhotosDir, photo.fileName));
      if (!p.isWithin(canonPhotosDir, destPath)) {
        throw FormatException(
          'Güvenli olmayan hedef dosya yolu reddedildi: ${photo.fileName}',
        );
      }
      final outFile = File(destPath);
      await outFile.writeAsBytes(photo.bytes, flush: true);
      restoredPhotoPathsByZipName[photo.fileName] = destPath;
    }

    final db = await _databaseService.database;
    await db.transaction((txn) async {
      await txn.delete('photos');
      await txn.delete('entry_photos');
      await txn.delete('experience_items');
      await txn.delete('followup_notes');
      await txn.delete('followup_timeline');
      await txn.delete('followup_links');
      await txn.delete('followup_saved_filters');
      try {
        await txn.delete('followup_fts');
      } catch (_) {}
      await txn.delete('entries');
      await txn.delete('extra_tasks');
      await txn.delete('supervisors');
      await txn.delete('training_info');
      await txn.delete('logbooks');
      await txn.delete('lookups');
      await txn.delete('profile');

      for (final row in (data['logbooks'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert('logbooks', _filterColumns(row, 'logbooks'));
      }
      for (final row in (data['supervisors'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert('supervisors', _filterColumns(row, 'supervisors'));
      }
      for (final row in (data['entries'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert('entries', _filterColumns(row, 'entries'));
      }
      for (final row in (data['extra_tasks'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert('extra_tasks', _filterColumns(row, 'extra_tasks'));
      }
      for (final row in (data['entry_photos'] as List? ?? const [])) {
        if (row is! Map) continue;
        final zipFileName = row['zip_file_name'] as String?;
        final map = _filterColumns(row, 'entry_photos');
        map['dosya_yolu'] = (zipFileName != null &&
                restoredPhotoPathsByZipName.containsKey(zipFileName))
            ? restoredPhotoPathsByZipName[zipFileName]!
            : '';
        await txn.insert('entry_photos', map);

        // If v1 backup without `photos` array, also populate `photos` table
        if (data['photos'] == null) {
          final entryId = map['entry_id'] as String?;
          final extraId = map['extra_task_id'] as String?;
          if (entryId != null && entryId.isNotEmpty) {
            await txn.insert(
              'photos',
              {
                'id': map['id'],
                'owner_type': 'entry',
                'owner_id': entryId,
                'path': map['dosya_yolu'],
                'sira': map['sira'] ?? 1,
                'from_scan': 0,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (extraId != null && extraId.isNotEmpty) {
            await txn.insert(
              'photos',
              {
                'id': map['id'],
                'owner_type': 'extra_task',
                'owner_id': extraId,
                'path': map['dosya_yolu'],
                'sira': map['sira'] ?? 1,
                'from_scan': 0,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }

      for (final row in (data['photos'] as List? ?? const [])) {
        if (row is! Map) continue;
        final zipFileName = row['zip_file_name'] as String?;
        final map = _filterColumns(row, 'photos');
        map['path'] = (zipFileName != null &&
                restoredPhotoPathsByZipName.containsKey(zipFileName))
            ? restoredPhotoPathsByZipName[zipFileName]!
            : '';
        await txn.insert(
          'photos',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in (data['experience_items'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'experience_items',
          _filterColumns(row, 'experience_items'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in (data['followup_notes'] as List? ?? const [])) {
        if (row is! Map) continue;
        final map = _filterColumns(row, 'followup_notes');
        await txn.insert(
          'followup_notes',
          map,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        try {
          await txn.insert('followup_fts', {
            'note_id': map['id'],
            'search_text_norm': map['search_text_norm'] ?? '',
            'search_codes_norm': map['search_codes_norm'] ?? '',
          });
        } catch (_) {}
      }
      for (final row in (data['followup_timeline'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'followup_timeline',
          _filterColumns(row, 'followup_timeline'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in (data['followup_links'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'followup_links',
          _filterColumns(row, 'followup_links'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in (data['followup_saved_filters'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'followup_saved_filters',
          _filterColumns(row, 'followup_saved_filters'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in (data['profile'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert('profile', _filterColumns(row, 'profile'));
      }
      for (final row in (data['training_info'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'training_info',
          _filterColumns(row, 'training_info'),
        );
      }
      for (final row in (data['lookups'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'lookups',
          _filterColumns(row, 'lookups'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in (data['app_settings'] as List? ?? const [])) {
        if (row is! Map) continue;
        await txn.insert(
          'app_settings',
          _filterColumns(row, 'app_settings'),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
