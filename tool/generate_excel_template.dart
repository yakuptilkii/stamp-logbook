import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:logbook/data/services/excel_export_service.dart';
import 'package:logbook/domain/models/catalog_models.dart';
import 'package:logbook/domain/models/logbook_models.dart';

void main() {
  final service = ExcelExportService();
  Directory('assets/templates').createSync(recursive: true);
  Directory('docs').createSync(recursive: true);

  // 1. Generate base blank template `assets/templates/ojt_template.xlsx`
  final baseArchive = service.createBaseTemplateArchive(catalogCode: 'B1');
  final templateBytes = ZipEncoder().encode(baseArchive);
  File('assets/templates/ojt_template.xlsx').writeAsBytesSync(templateBytes);

  // 2. Faz 0 Step 4: 20 fake entries + 3 extra tasks full & completed-only sample outputs
  final b1Json = json.decode(
    File('assets/catalogs/catalog_b1_v1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final chapters = (b1Json['chapters'] as List)
      .map((e) => ChapterModel.fromMap(e as Map<String, dynamic>))
      .toList();
  final tasks = (b1Json['tasks'] as List)
      .map((e) => TaskModel.fromMap(e as Map<String, dynamic>))
      .toList();

  final sampleEntries = <EntryModel>[];
  for (var i = 0; i < 20; i++) {
    final task = tasks[i * 15];
    sampleEntries.add(
      EntryModel(
        id: 'sample_entry_${i + 1}',
        logbookId: 'sample_b1',
        taskId: task.id,
        tarih: DateTime(2026, 10, (i % 28) + 1),
        location: i.isEven ? 'IST' : 'SAW',
        acType: i.isEven ? 'B737-800' : 'A320-200',
        registration: i.isEven ? 'TC-JNA' : 'TC-JPK',
        kayitRef: 'WO-2026-${1000 + i}\nTC-${200 + i}',
        supervisorId: 'sup_1',
        supervisorName: 'Ahmet Yılmaz',
        aktifMi: true,
        olusturma: DateTime(2026, 10, (i % 28) + 1),
        guncelleme: DateTime(2026, 10, (i % 28) + 1),
      ),
    );
  }

  final sampleExtras = <ExtraTaskModel>[
    ExtraTaskModel(
      id: 'ext_1',
      logbookId: 'sample_b1',
      chapterNo: '24',
      aciklama: 'Inspect emergency power supply battery pack connector',
      tarih: DateTime(2026, 10, 12),
      location: 'IST',
      acType: 'B737-800',
      registration: 'TC-JNA',
      kayitRef: 'WO-2026-9001',
      supervisorId: 'sup_1',
      supervisorName: 'Ahmet Yılmaz',
      sira: 1,
      olusturma: DateTime(2026, 10, 12),
      guncelleme: DateTime(2026, 10, 12),
    ),
    ExtraTaskModel(
      id: 'ext_2',
      logbookId: 'sample_b1',
      chapterNo: '32',
      aciklama: 'Perform special NDT eddy current check on MLG wheel hub',
      tarih: DateTime(2026, 10, 18),
      location: 'SAW',
      acType: 'A320-200',
      registration: 'TC-JPK',
      kayitRef: 'WO-2026-9002',
      supervisorId: 'sup_1',
      supervisorName: 'Ahmet Yılmaz',
      sira: 2,
      olusturma: DateTime(2026, 10, 18),
      guncelleme: DateTime(2026, 10, 18),
    ),
    ExtraTaskModel(
      id: 'ext_3',
      logbookId: 'sample_b1',
      chapterNo: '71',
      aciklama: 'Inspect fan cowl thermal blanket attachment clips',
      tarih: DateTime(2026, 10, 25),
      location: 'IST',
      acType: 'B737-800',
      registration: 'TC-JNA',
      kayitRef: 'WO-2026-9003',
      supervisorId: 'sup_1',
      supervisorName: 'Ahmet Yılmaz',
      sira: 3,
      olusturma: DateTime(2026, 10, 25),
      guncelleme: DateTime(2026, 10, 25),
    ),
  ];

  final profile = ProfileModel(
    adSoyad: 'Yakup Kaya',
    dogumTarihi: DateTime(1998, 5, 14),
    lisansNo: 'TR.66.01234',
    lisansKategorisi: 'B1.1',
  );
  final training = TrainingInfoModel(
    logbookId: 'sample_b1',
    kurulus: 'Turkish Technic Inc.',
    onayNo: 'TR.145.0001',
    location: 'IST',
    baslangicTarihi: DateTime(2025, 1, 15),
    bitisTarihi: DateTime(2026, 11, 7),
  );

  final fullResult = service.generateExcel(
    ExcelExportInput(
      catalogCode: 'B1',
      profile: profile,
      trainingInfo: training,
      chapters: chapters,
      tasks: tasks,
      activeEntries: sampleEntries,
      extraTasks: sampleExtras,
      supervisorNamesById: const {'sup_1': 'Ahmet Yılmaz'},
      mode: ExcelExportMode.fullLogbook,
      exportDate: DateTime(2026, 11, 7),
    ),
  );

  final completedResult = service.generateExcel(
    ExcelExportInput(
      catalogCode: 'B1',
      profile: profile,
      trainingInfo: training,
      chapters: chapters,
      tasks: tasks,
      activeEntries: sampleEntries,
      extraTasks: sampleExtras,
      supervisorNamesById: const {'sup_1': 'Ahmet Yılmaz'},
      mode: ExcelExportMode.completedOnly,
      exportDate: DateTime(2026, 11, 7),
    ),
  );

  File('docs/${fullResult.fileName}').writeAsBytesSync(fullResult.bytes);
  File('docs/${completedResult.fileName}').writeAsBytesSync(completedResult.bytes);

  stdout.writeln('Created assets/templates/ojt_template.xlsx');
  stdout.writeln('Created docs/${fullResult.fileName} (${fullResult.bytes.length} bytes)');
  stdout.writeln('Created docs/${completedResult.fileName} (${completedResult.bytes.length} bytes)');
}
