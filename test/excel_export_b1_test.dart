import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/domain/models/catalog_models.dart';
import 'package:logbook/domain/models/logbook_models.dart';

void main() {
  final templateBytes = File('assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri.xlsx').readAsBytesSync();

  final chapter = const ChapterModel(
    id: 'c1',
    catalog: 'B1',
    ataNo: '05-00',
    ad: 'TIME LIMITS/MAINTENANCE CHECKS',
    sira: 1,
  );

  final task = const TaskModel(
    id: 'B11-05-01',
    chapterId: 'c1',
    catalog: 'B1',
    no: 1,
    aciklama: 'Perform preflight/daily check',
    uzunMu: false,
    ortakAnahtar: 'B11-05-01',
    isTipi: TaskType.ground,
    pdfPage: 1,
    pdfYCenter: 162.41,
    xlsxRow: 5,
  );

  final entry = EntryModel(
    id: 'e1',
    logbookId: 'lb1',
    taskId: 'B11-05-01',
    tarih: DateTime(2026, 11, 7),
    location: 'ist',
    acType: 'A330',
    registration: 'tc-jna',
    bakimTipi: 'Line',
    sureSaat: 1.5,
    kayitRef: 'WO 2611-0042 / TC 0017',
    supervisorId: 's1',
    supervisorName: 'Mehmet Demir',
    aktifMi: true,
    olusturma: DateTime(2026, 11, 7),
    guncelleme: DateTime(2026, 11, 7),
  );

  final extra = ExtraTaskModel(
    id: 'ex1',
    logbookId: 'lb1',
    chapterNo: '24',
    aciklama: 'IDG Yağ Seviyesi Kontrolü ve Tamamlama',
    isTipi: TaskType.ground,
    tarih: DateTime(2026, 11, 8),
    location: 'saw',
    acType: 'B737',
    registration: 'tc-jfe',
    bakimTipi: 'Line',
    sureSaat: 0.5,
    kayitRef: 'WO 2611-0099',
    supervisorId: 's1',
    supervisorName: 'Mehmet Demir',
    sira: 1,
    olusturma: DateTime(2026, 11, 8),
    guncelleme: DateTime(2026, 11, 8),
  );

  test('B1.1 Full Logbook Excel Export generates valid file with template and Ek İşler', () {
    final service = ExcelExportService();

    final input = ExcelExportInput(
      catalogCode: 'B1',
      profile: const ProfileModel(adSoyad: 'Ahmet Yılmaz'),
      trainingInfo: const TrainingInfoModel(logbookId: 'lb1'),
      chapters: [chapter],
      tasks: [task],
      activeEntries: [entry],
      extraTasks: [extra],
      supervisorNamesById: {'s1': 'Mehmet Demir'},
      mode: ExcelExportMode.fullLogbook,
      includeExtraTasks: true,
      exportDate: DateTime(2026, 11, 11),
    );

    final result = service.generateExcel(input, templateBytes: templateBytes);

    expect(result.bytes.isNotEmpty, isTrue);
    expect(result.fileName, equals('STAMP_B1.1_Logbook_AhmetYilmaz_11112026.xlsx'));
    expect(result.exportedTasksCount, equals(1));
    expect(result.exportedExtraTasksCount, equals(1));
  });

  test('B1.1 Completed Only Excel Export generates valid 17-col file without cover page', () {
    final service = ExcelExportService();

    final input = ExcelExportInput(
      catalogCode: 'B1',
      profile: const ProfileModel(adSoyad: 'Ahmet Yılmaz'),
      trainingInfo: const TrainingInfoModel(logbookId: 'lb1'),
      chapters: [chapter],
      tasks: [task],
      activeEntries: [entry],
      extraTasks: [extra],
      supervisorNamesById: {'s1': 'Mehmet Demir'},
      mode: ExcelExportMode.completedOnly,
      includeExtraTasks: true,
      exportDate: DateTime(2026, 11, 11),
    );

    final result = service.generateExcel(input, templateBytes: templateBytes);

    expect(result.bytes.isNotEmpty, isTrue);
    expect(result.fileName, equals('STAMP_B1.1_Yapilanlar_AhmetYilmaz_11112026.xlsx'));
    expect(result.exportedTasksCount, equals(1));
    expect(result.exportedChaptersCount, equals(1));
    expect(result.exportedExtraTasksCount, equals(1));
  });
}
