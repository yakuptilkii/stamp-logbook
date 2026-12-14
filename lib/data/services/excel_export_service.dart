import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import '../../core/utils/date_formatter.dart';
import '../../domain/models/catalog_models.dart';
import '../../domain/models/experience_models.dart';
import '../../domain/models/followup_models.dart';
import '../../domain/models/logbook_models.dart';
import 'pdf_export_service.dart';

enum ExcelExportMode {
  fullLogbook, // "Deftere Dönüştür"
  completedOnly, // "Yapılan İşleri İndir" (Yol B)
}

class ExcelExportInput {
  final String catalogCode; // 'B1' or 'B2'
  final ProfileModel profile;
  final TrainingInfoModel trainingInfo;
  final List<ChapterModel> chapters;
  final List<TaskModel> tasks;
  final List<EntryModel> activeEntries;
  final List<ExtraTaskModel> extraTasks;
  final Map<String, String> supervisorNamesById;
  final ExcelExportMode mode;
  final bool includeExtraTasks;
  final DateTime exportDate;

  ExcelExportInput({
    required this.catalogCode,
    required this.profile,
    required this.trainingInfo,
    required this.chapters,
    required this.tasks,
    required this.activeEntries,
    required this.extraTasks,
    required this.supervisorNamesById,
    required this.mode,
    this.includeExtraTasks = true,
    DateTime? exportDate,
  }) : exportDate = exportDate ?? DateTime.now();
}

class ExperienceExcelExportInput {
  final String licenseCategory;
  final ProfileModel profile;
  final TrainingInfoModel? trainingInfo;
  final List<ExperienceItemModel> items;
  final List<AtaChapterModel> ataChapters;
  final Map<String, String> supervisorNamesById;
  final ExperienceExcelSortMode sortMode;
  final DateTime exportDate;

  ExperienceExcelExportInput({
    this.licenseCategory = 'B1',
    required this.profile,
    this.trainingInfo,
    required this.items,
    required this.ataChapters,
    required this.supervisorNamesById,
    ExperienceExcelSortMode? sortMode,
    ExperienceExcelSortMode? sortOrder,
    DateTime? exportDate,
  })  : sortMode =
            sortMode ?? sortOrder ?? ExperienceExcelSortMode.byChapter,
        exportDate = exportDate ?? DateTime.now();
}

class ExcelExportResult {
  final Uint8List bytes;
  final String fileName;
  final int exportedTasksCount;
  final int exportedChaptersCount;
  final int exportedExtraTasksCount;

  const ExcelExportResult({
    required this.bytes,
    required this.fileName,
    required this.exportedTasksCount,
    required this.exportedChaptersCount,
    required this.exportedExtraTasksCount,
  });
}

class ExcelExportService {
  static String buildFileName({
    required String catalogCode,
    required String fullName,
    required ExcelExportMode mode,
    required DateTime date,
  }) {
    final cleanedName = sanitizeNameForFile(fullName);
    final stamp = DateFormatter.toFileStamp(date);
    if (catalogCode.toUpperCase().startsWith('B1')) {
      if (mode == ExcelExportMode.completedOnly) {
        return 'STAMP_B1.1_Yapilanlar_${cleanedName}_$stamp.xlsx';
      }
      return 'STAMP_B1.1_Logbook_${cleanedName}_$stamp.xlsx';
    }
    final cat = catalogCode.toUpperCase();
    if (mode == ExcelExportMode.completedOnly) {
      return 'Logbook_${cat}_Yapilanlar_${cleanedName}_$stamp.xlsx';
    }
    return 'Logbook_${cat}_${cleanedName}_$stamp.xlsx';
  }

  /// Section 5.3 Tab 4: `STAMP_Experience_AdSoyad_08112026.xlsx`
  static String buildExperienceFileName({
    required String fullName,
    required DateTime date,
  }) {
    final cleanedName = sanitizeNameForFile(fullName);
    final stamp = DateFormatter.toFileStamp(date);
    return 'STAMP_Experience_${cleanedName}_$stamp.xlsx';
  }

  static String sanitizeNameForFile(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Teknisyen';
    final map = {
      'İ': 'I',
      'I': 'I',
      'ı': 'i',
      'Ş': 'S',
      'ş': 's',
      'Ğ': 'G',
      'ğ': 'g',
      'Ü': 'U',
      'ü': 'u',
      'Ö': 'O',
      'ö': 'o',
      'Ç': 'C',
      'ç': 'c',
    };
    final sb = StringBuffer();
    for (final part in trimmed.split(RegExp(r'\s+'))) {
      if (part.isEmpty) continue;
      for (var i = 0; i < part.length; i++) {
        final ch = part[i];
        final mapped = map[ch] ?? ch;
        if (RegExp(r'[a-zA-Z0-9]').hasMatch(mapped)) {
          sb.write(i == 0 ? mapped.toUpperCase() : mapped);
        }
      }
    }
    final res = sb.toString();
    return res.isEmpty ? 'Teknisyen' : res;
  }

  Archive createBaseTemplateArchive({String catalogCode = 'B1'}) {
    final archive = Archive();

    _addUtf8File(archive, '[Content_Types].xml', _buildContentTypesXml());
    _addUtf8File(archive, '_rels/.rels', _buildRootRelsXml());
    _addUtf8File(archive, 'xl/workbook.xml', _buildWorkbookXml());
    _addUtf8File(
      archive,
      'xl/_rels/workbook.xml.rels',
      _buildWorkbookRelsXml(),
    );
    _addUtf8File(archive, 'xl/styles.xml', _buildStylesXml());

    final emptyInput = ExcelExportInput(
      catalogCode: catalogCode,
      profile: const ProfileModel(),
      trainingInfo: const TrainingInfoModel(logbookId: 'template'),
      chapters: const [],
      tasks: const [],
      activeEntries: const [],
      extraTasks: const [],
      supervisorNamesById: const {},
      mode: ExcelExportMode.fullLogbook,
    );

    _addUtf8File(
      archive,
      'xl/worksheets/sheet1.xml',
      _buildCoverSheetXml(emptyInput),
    );
    _addUtf8File(
      archive,
      'xl/worksheets/sheet2.xml',
      _buildTasksSheetXml(emptyInput).xml,
    );
    _addUtf8File(
      archive,
      'xl/worksheets/sheet3.xml',
      _buildAdditionalTasksSheetXml(emptyInput),
    );

    return archive;
  }

  ExcelExportResult generateExcel(
    ExcelExportInput input, {
    Uint8List? templateBytes,
  }) {
    if (input.catalogCode.toUpperCase().startsWith('B1')) {
      return _generateB1Excel(input, templateBytes: templateBytes);
    }

    final activeByTaskId = <String, EntryModel>{};
    for (final entry in input.activeEntries) {
      if (entry.aktifMi) {
        activeByTaskId[entry.taskId] = entry;
      }
    }

    final Archive baseArchive;
    if (templateBytes != null && templateBytes.isNotEmpty) {
      baseArchive = ZipDecoder().decodeBytes(templateBytes);
    } else {
      baseArchive = createBaseTemplateArchive(catalogCode: input.catalogCode);
    }

    final outArchive = Archive();
    for (final file in baseArchive.files) {
      if (file.name == 'xl/worksheets/sheet1.xml' ||
          file.name == 'xl/worksheets/sheet2.xml' ||
          file.name == 'xl/worksheets/sheet3.xml') {
        continue;
      }
      outArchive.addFile(file);
    }

    final coverXml = _buildCoverSheetXml(input);
    final tasksSheet = _buildTasksSheetXml(
      input,
      activeByTaskId: activeByTaskId,
    );
    final additionalXml = _buildAdditionalTasksSheetXml(input);

    _addUtf8File(outArchive, 'xl/worksheets/sheet1.xml', coverXml);
    _addUtf8File(outArchive, 'xl/worksheets/sheet2.xml', tasksSheet.xml);
    _addUtf8File(outArchive, 'xl/worksheets/sheet3.xml', additionalXml);

    final encoded = ZipEncoder().encode(outArchive);
    final fileName = buildFileName(
      catalogCode: input.catalogCode,
      fullName: input.profile.adSoyad,
      mode: input.mode,
      date: input.exportDate,
    );

    return ExcelExportResult(
      bytes: Uint8List.fromList(encoded),
      fileName: fileName,
      exportedTasksCount: tasksSheet.exportedTaskCount,
      exportedChaptersCount: tasksSheet.exportedChapterCount,
      exportedExtraTasksCount: input.extraTasks.length,
    );
  }

  ExcelExportResult _generateB1Excel(
    ExcelExportInput input, {
    Uint8List? templateBytes,
  }) {
    Uint8List? resolved = templateBytes;
    if (resolved == null || resolved.isEmpty) {
      final f = File(
        'assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri.xlsx',
      );
      if (f.existsSync()) {
        resolved = f.readAsBytesSync();
      }
    }

    if (resolved == null || resolved.isEmpty) {
      throw StateError(
        'B1.1 Excel template not found at assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri.xlsx',
      );
    }

    final baseArchive = ZipDecoder().decodeBytes(resolved);

    if (input.mode == ExcelExportMode.fullLogbook) {
      return _generateB1FullLogbook(input, baseArchive);
    } else {
      return _generateB1CompletedOnly(input, baseArchive);
    }
  }

  ExcelExportResult _generateB1FullLogbook(
    ExcelExportInput input,
    Archive baseArchive,
  ) {
    final activeByTaskId = <String, EntryModel>{};
    for (final entry in input.activeEntries) {
      if (entry.aktifMi) {
        activeByTaskId[entry.taskId] = entry;
      }
    }

    final tasksById = <String, TaskModel>{};
    for (final t in input.tasks) {
      tasksById[t.id] = t;
    }

    final sheet1File = baseArchive.findFile('xl/worksheets/sheet1.xml');
    if (sheet1File == null) {
      throw StateError('sheet1.xml not found in B1.1 template');
    }
    var sheet1Xml = utf8.decode(sheet1File.content as List<int>);

    var exportedTasksCount = 0;

    for (final entry in activeByTaskId.values) {
      final task = tasksById[entry.taskId];
      if (task == null || task.xlsxRow == null) continue;

      final r = task.xlsxRow!;
      final supName = entry.supervisorName ??
          input.supervisorNamesById[entry.supervisorId] ??
          '';

      final date = DateFormatter.toExcelDisplay(entry.tarih);
      final loc = _xmlEscape(entry.location.toUpperCase());
      final type = _xmlEscape(entry.acType);
      final reg = _xmlEscape(entry.registration.toUpperCase());
      final maint = _xmlEscape(entry.bakimTipi);
      final hours = entry.sureSaat != null
          ? entry.sureSaat!.toString().replaceAll('.', ',')
          : '';
      final ref = _xmlEscape(entry.kayitRef);
      final sup = _xmlEscape(supName);

      final replacement =
          '<c r="J$r" s="20" t="inlineStr"><is><t>$date</t></is></c>'
          '<c r="K$r" s="18" t="inlineStr"><is><t>$loc</t></is></c>'
          '<c r="L$r" s="18" t="inlineStr"><is><t>$type</t></is></c>'
          '<c r="M$r" s="18" t="inlineStr"><is><t>$reg</t></is></c>'
          '<c r="N$r" s="18" t="inlineStr"><is><t>$maint</t></is></c>'
          '<c r="O$r" s="18" t="inlineStr"><is><t>$hours</t></is></c>'
          '<c r="P$r" s="19" t="inlineStr"><is><t>$ref</t></is></c>'
          '<c r="Q$r" s="24" t="inlineStr"><is><t>$sup</t></is></c>';

      final pattern = RegExp('<c r="J$r".*?<c r="Q$r".*?(?:/>|</c>)');
      if (pattern.hasMatch(sheet1Xml)) {
        sheet1Xml = sheet1Xml.replaceFirst(pattern, replacement);
        exportedTasksCount++;
      }
    }

    final stylesFile = baseArchive.findFile('xl/styles.xml');
    var stylesXml = stylesFile != null
        ? utf8.decode(stylesFile.content as List<int>)
        : '';
    if (stylesXml.isNotEmpty &&
        !stylesXml.contains('fontId="4" fillId="0" borderId="7" applyAlignment="1"')) {
      stylesXml = stylesXml.replaceFirstMapped(
        RegExp(r'<cellXfs count="(\d+)">'),
        (m) => '<cellXfs count="${int.parse(m.group(1)!) + 1}">',
      );
      stylesXml = stylesXml.replaceFirst(
        '</cellXfs>',
        '<xf numFmtId="0" fontId="4" fillId="0" borderId="7" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf></cellXfs>',
      );
    }

    final outArchive = Archive();
    final includeExtra =
        input.includeExtraTasks && input.extraTasks.isNotEmpty;

    for (final file in baseArchive.files) {
      if (file.name == 'xl/worksheets/sheet1.xml') {
        _addUtf8File(outArchive, file.name, sheet1Xml);
      } else if (file.name == 'xl/styles.xml') {
        _addUtf8File(outArchive, file.name, stylesXml);
      } else if (includeExtra && file.name == 'xl/workbook.xml') {
        var wbXml = utf8.decode(file.content as List<int>);
        wbXml = wbXml.replaceFirst(
          '</sheets>',
          '<sheet xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" name="Ek İşler" sheetId="2" state="visible" r:id="rId4"/></sheets>',
        );
        _addUtf8File(outArchive, file.name, wbXml);
      } else if (includeExtra && file.name == 'xl/_rels/workbook.xml.rels') {
        var relsXml = utf8.decode(file.content as List<int>);
        relsXml = relsXml.replaceFirst(
          '</Relationships>',
          '<Relationship Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="/xl/worksheets/sheet2.xml" Id="rId4"/></Relationships>',
        );
        _addUtf8File(outArchive, file.name, relsXml);
      } else if (includeExtra && file.name == '[Content_Types].xml') {
        var ctXml = utf8.decode(file.content as List<int>);
        ctXml = ctXml.replaceFirst(
          '</Types>',
          '<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
        );
        _addUtf8File(outArchive, file.name, ctXml);
      } else {
        outArchive.addFile(file);
      }
    }

    if (includeExtra) {
      final extraSheetXml = _buildB1ExtraTasksSheetXml(input);
      _addUtf8File(outArchive, 'xl/worksheets/sheet2.xml', extraSheetXml);
    }

    final encoded = ZipEncoder().encode(outArchive);
    final fileName = buildFileName(
      catalogCode: input.catalogCode,
      fullName: input.profile.adSoyad,
      mode: input.mode,
      date: input.exportDate,
    );

    return ExcelExportResult(
      bytes: Uint8List.fromList(encoded),
      fileName: fileName,
      exportedTasksCount: exportedTasksCount,
      exportedChaptersCount: input.chapters.length,
      exportedExtraTasksCount: includeExtra ? input.extraTasks.length : 0,
    );
  }

  ExcelExportResult _generateB1CompletedOnly(
    ExcelExportInput input,
    Archive baseArchive,
  ) {
    final activeByTaskId = <String, EntryModel>{};
    for (final entry in input.activeEntries) {
      if (entry.aktifMi) {
        activeByTaskId[entry.taskId] = entry;
      }
    }

    final tasksByChapterId = <String, List<TaskModel>>{};
    for (final t in input.tasks) {
      tasksByChapterId.putIfAbsent(t.chapterId, () => []).add(t);
    }
    for (final list in tasksByChapterId.values) {
      list.sort((a, b) => a.no.compareTo(b.no));
    }

    final sortedChapters = [...input.chapters]
      ..sort((a, b) => a.sira.compareTo(b.sira));

    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln(
      '<row r="1" ht="14" customHeight="1"><c r="A1" s="1" t="inlineStr"><is><t>Tablo 1: B1.1 Temel Bak&#305;m Deneyimi Kay&#305;t Defteri</t></is></c></row>',
    );
    rowsBuffer.writeln(_buildB1HeaderRow2Xml());
    rowsBuffer.writeln(_buildB1HeaderRow3Xml());

    var currentRow = 4;
    var exportedTasksCount = 0;
    var exportedChaptersCount = 0;

    for (final ch in sortedChapters) {
      final chTasks = tasksByChapterId[ch.id] ?? const <TaskModel>[];
      final tasksToWrite =
          chTasks.where((t) => activeByTaskId.containsKey(t.id)).toList();
      if (tasksToWrite.isEmpty) continue;

      exportedChaptersCount++;

      // Section banner if any (e.g. Turbine Engines)
      if (ch.section != null) {
        rowsBuffer.writeln(
          '<row r="$currentRow" ht="10.6" customHeight="1">'
          '<c r="A$currentRow" s="21" t="n"/>'
          '<c r="B$currentRow" s="22" t="inlineStr"><is><t>${_xmlEscape(ch.section!)}</t></is></c>'
          '<c r="C$currentRow" s="23" t="inlineStr"><is><t></t></is></c>'
          '</row>',
        );
        currentRow++;
      }

      // Chapter banner
      rowsBuffer.writeln(
        '<row r="$currentRow" ht="10.6" customHeight="1">'
        '<c r="A$currentRow" s="15" t="n"/>'
        '<c r="B$currentRow" s="16" t="inlineStr"><is><t>${_xmlEscape(ch.ataNo)}</t></is></c>'
        '<c r="C$currentRow" s="17" t="inlineStr"><is><t>${_xmlEscape(ch.ad)}</t></is></c>'
        '</row>',
      );
      currentRow++;

      for (final task in tasksToWrite) {
        final entry = activeByTaskId[task.id]!;
        exportedTasksCount++;

        final supName = entry.supervisorName ??
            input.supervisorNamesById[entry.supervisorId] ??
            '';

        final date = DateFormatter.toExcelDisplay(entry.tarih);
        final loc = _xmlEscape(entry.location.toUpperCase());
        final type = _xmlEscape(entry.acType);
        final reg = _xmlEscape(entry.registration.toUpperCase());
        final maint = _xmlEscape(entry.bakimTipi);
        final hours = entry.sureSaat != null
            ? entry.sureSaat!.toString().replaceAll('.', ',')
            : '';
        final ref = _xmlEscape(entry.kayitRef);
        final sup = _xmlEscape(supName);

        // Columns D..I: 'x' on matching taskType
        // In template row 3: D=Söküm/Takım, E=Test/Ayar, F=Yer işl, G=Kontrol, H=Tamir/MEL, I=Arıza gid
        final dX = task.taskType == TaskType.removeInstall
            ? '<is><t>x</t></is>'
            : '';
        final eX = task.taskType == TaskType.testAdjust
            ? '<is><t>x</t></is>'
            : '';
        final fX =
            task.taskType == TaskType.ground ? '<is><t>x</t></is>' : '';
        final gX =
            task.taskType == TaskType.inspect ? '<is><t>x</t></is>' : '';
        final hX =
            task.taskType == TaskType.repairMel ? '<is><t>x</t></is>' : '';
        final iX = task.taskType == TaskType.troubleshoot
            ? '<is><t>x</t></is>'
            : '';

        rowsBuffer.writeln(
          '<row r="$currentRow" ht="21.25" customHeight="1">'
          '<c r="A$currentRow" s="18" t="n"><v>${task.no}</v></c>'
          '<c r="B$currentRow" s="18" t="n"/>'
          '<c r="C$currentRow" s="19" t="inlineStr"><is><t>${_xmlEscape(task.aciklama)}</t></is></c>'
          '<c r="D$currentRow" s="18" ${dX.isNotEmpty ? 't="inlineStr">$dX' : 't="n"'}></c>'
          '<c r="E$currentRow" s="18" ${eX.isNotEmpty ? 't="inlineStr">$eX' : 't="n"'}></c>'
          '<c r="F$currentRow" s="18" ${fX.isNotEmpty ? 't="inlineStr">$fX' : 't="n"'}></c>'
          '<c r="G$currentRow" s="18" ${gX.isNotEmpty ? 't="inlineStr">$gX' : 't="n"'}></c>'
          '<c r="H$currentRow" s="18" ${hX.isNotEmpty ? 't="inlineStr">$hX' : 't="n"'}></c>'
          '<c r="I$currentRow" s="18" ${iX.isNotEmpty ? 't="inlineStr">$iX' : 't="n"'}></c>'
          '<c r="J$currentRow" s="20" t="inlineStr"><is><t>$date</t></is></c>'
          '<c r="K$currentRow" s="18" t="inlineStr"><is><t>$loc</t></is></c>'
          '<c r="L$currentRow" s="18" t="inlineStr"><is><t>$type</t></is></c>'
          '<c r="M$currentRow" s="18" t="inlineStr"><is><t>$reg</t></is></c>'
          '<c r="N$currentRow" s="18" t="inlineStr"><is><t>$maint</t></is></c>'
          '<c r="O$currentRow" s="18" t="inlineStr"><is><t>$hours</t></is></c>'
          '<c r="P$currentRow" s="19" t="inlineStr"><is><t>$ref</t></is></c>'
          '<c r="Q$currentRow" s="24" t="inlineStr"><is><t>$sup</t></is></c>'
          '</row>',
        );
        currentRow++;
      }
    }

    final sheetXml =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetPr><outlinePr summaryBelow="1" summaryRight="1"/><pageSetUpPr fitToPage="1"/></sheetPr>'
        '<dimension ref="A1:Q${currentRow - 1}"/>'
        '${_buildB1SheetViewsXml()}'
        '${_buildB1ColsXml()}'
        '<sheetData>\n$rowsBuffer</sheetData>'
        '<pageMargins left="0.25" right="0.25" top="0.5" bottom="0.5" header="0.25" footer="0.25"/>'
        '<pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>'
        '<headerFooter><oddFooter>&amp;RTablo 1 / B1.1</oddFooter></headerFooter>'
        '</worksheet>';

    final stylesFile = baseArchive.findFile('xl/styles.xml');
    var stylesXml = stylesFile != null
        ? utf8.decode(stylesFile.content as List<int>)
        : '';
    if (stylesXml.isNotEmpty &&
        !stylesXml.contains('fontId="4" fillId="0" borderId="7" applyAlignment="1"')) {
      stylesXml = stylesXml.replaceFirstMapped(
        RegExp(r'<cellXfs count="(\d+)">'),
        (m) => '<cellXfs count="${int.parse(m.group(1)!) + 1}">',
      );
      stylesXml = stylesXml.replaceFirst(
        '</cellXfs>',
        '<xf numFmtId="0" fontId="4" fillId="0" borderId="7" applyAlignment="1"><alignment horizontal="left" vertical="top" wrapText="1"/></xf></cellXfs>',
      );
    }

    final outArchive = Archive();
    final includeExtra =
        input.includeExtraTasks && input.extraTasks.isNotEmpty;

    for (final file in baseArchive.files) {
      if (file.name == 'xl/worksheets/sheet1.xml') {
        _addUtf8File(outArchive, file.name, sheetXml);
      } else if (file.name == 'xl/styles.xml') {
        _addUtf8File(outArchive, file.name, stylesXml);
      } else if (includeExtra && file.name == 'xl/workbook.xml') {
        var wbXml = utf8.decode(file.content as List<int>);
        wbXml = wbXml.replaceFirst(
          '</sheets>',
          '<sheet xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" name="Ek İşler" sheetId="2" state="visible" r:id="rId4"/></sheets>',
        );
        _addUtf8File(outArchive, file.name, wbXml);
      } else if (includeExtra && file.name == 'xl/_rels/workbook.xml.rels') {
        var relsXml = utf8.decode(file.content as List<int>);
        relsXml = relsXml.replaceFirst(
          '</Relationships>',
          '<Relationship Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="/xl/worksheets/sheet2.xml" Id="rId4"/></Relationships>',
        );
        _addUtf8File(outArchive, file.name, relsXml);
      } else if (includeExtra && file.name == '[Content_Types].xml') {
        var ctXml = utf8.decode(file.content as List<int>);
        ctXml = ctXml.replaceFirst(
          '</Types>',
          '<Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
        );
        _addUtf8File(outArchive, file.name, ctXml);
      } else {
        outArchive.addFile(file);
      }
    }

    if (includeExtra) {
      final extraSheetXml = _buildB1ExtraTasksSheetXml(input);
      _addUtf8File(outArchive, 'xl/worksheets/sheet2.xml', extraSheetXml);
    }

    final encoded = ZipEncoder().encode(outArchive);
    final fileName = buildFileName(
      catalogCode: input.catalogCode,
      fullName: input.profile.adSoyad,
      mode: input.mode,
      date: input.exportDate,
    );

    return ExcelExportResult(
      bytes: Uint8List.fromList(encoded),
      fileName: fileName,
      exportedTasksCount: exportedTasksCount,
      exportedChaptersCount: exportedChaptersCount,
      exportedExtraTasksCount: includeExtra ? input.extraTasks.length : 0,
    );
  }

  String _buildB1HeaderRow2Xml() {
    return '<row r="2" ht="13.6" customHeight="1">'
        '<c r="A2" s="2" t="inlineStr"><is><t>&#304;&#351;lem Say&#305;s&#305;</t></is></c>'
        '<c r="B2" s="3" t="inlineStr"><is><t>Chapter No</t></is></c>'
        '<c r="C2" s="4" t="inlineStr"><is><t>Yap&#305;lan &#304;&#351;lem</t></is></c>'
        '<c r="D2" s="5" t="inlineStr"><is><t>&#304;&#351;lem T&#252;r&#252;</t></is></c>'
        '<c r="E2" s="6" t="n"/>'
        '<c r="F2" s="6" t="n"/>'
        '<c r="G2" s="6" t="n"/>'
        '<c r="H2" s="6" t="n"/>'
        '<c r="I2" s="6" t="n"/>'
        '<c r="J2" s="7" t="inlineStr"><is><t>Tarih\n(GG/AA/YY)</t></is></c>'
        '<c r="K2" s="7" t="inlineStr"><is><t>Yer</t></is></c>'
        '<c r="L2" s="8" t="inlineStr"><is><t>Hava Arac&#305; veya\nKomp. Tipi</t></is></c>'
        '<c r="M2" s="9" t="inlineStr"><is><t>Hava Arac&#305; Kuyruk/\nKomp. Seri No</t></is></c>'
        '<c r="N2" s="7" t="inlineStr"><is><t>Bak&#305;m&#305;n\nTipi</t></is></c>'
        '<c r="O2" s="7" t="inlineStr"><is><t>Zaman\n(Saat)</t></is></c>'
        '<c r="P2" s="7" t="inlineStr"><is><t>Bak&#305;m kay&#305;t\nreferans&#305;</t></is></c>'
        '<c r="Q2" s="10" t="inlineStr"><is><t>Onaylay&#305;c&#305; Personel\n(M&#252;h&#252;r &amp; &#304;mza)</t></is></c>'
        '</row>';
  }

  String _buildB1HeaderRow3Xml() {
    return '<row r="3" ht="57.3" customHeight="1">'
        '<c r="A3" s="11" t="n"/>'
        '<c r="B3" s="12" t="n"/>'
        '<c r="C3" s="12" t="n"/>'
        '<c r="D3" s="13" t="inlineStr"><is><t>S&#246;k&#252;m/ Tak&#305;m</t></is></c>'
        '<c r="E3" s="13" t="inlineStr"><is><t>Test/ Ayar</t></is></c>'
        '<c r="F3" s="13" t="inlineStr"><is><t>Yer i&#351;lemleri</t></is></c>'
        '<c r="G3" s="13" t="inlineStr"><is><t>Kontrol</t></is></c>'
        '<c r="H3" s="13" t="inlineStr"><is><t>Tamir/ MEL</t></is></c>'
        '<c r="I3" s="13" t="inlineStr"><is><t>Ar&#305;za giderme</t></is></c>'
        '<c r="J3" s="12" t="n"/>'
        '<c r="K3" s="12" t="n"/>'
        '<c r="L3" s="12" t="n"/>'
        '<c r="M3" s="12" t="n"/>'
        '<c r="N3" s="12" t="n"/>'
        '<c r="O3" s="12" t="n"/>'
        '<c r="P3" s="12" t="n"/>'
        '<c r="Q3" s="14" t="n"/>'
        '</row>';
  }

  String _buildB1ColsXml() {
    return '<cols>'
        '<col width="3.46" customWidth="1" min="1" max="1"/>'
        '<col width="4.91" customWidth="1" min="2" max="2"/>'
        '<col width="39.08" customWidth="1" min="3" max="3"/>'
        '<col width="2.93" customWidth="1" min="4" max="4"/>'
        '<col width="2.91" customWidth="1" min="5" max="5"/>'
        '<col width="2.93" customWidth="1" min="6" max="6"/>'
        '<col width="2.93" customWidth="1" min="7" max="7"/>'
        '<col width="2.91" customWidth="1" min="8" max="8"/>'
        '<col width="2.93" customWidth="1" min="9" max="9"/>'
        '<col width="8.61" customWidth="1" min="10" max="10"/>'
        '<col width="8.97" customWidth="1" min="11" max="11"/>'
        '<col width="6.83" customWidth="1" min="12" max="12"/>'
        '<col width="5.46" customWidth="1" min="13" max="13"/>'
        '<col width="6.83" customWidth="1" min="14" max="14"/>'
        '<col width="7.18" customWidth="1" min="15" max="15"/>'
        '<col width="14.24" customWidth="1" min="16" max="16"/>'
        '<col width="14.21" customWidth="1" min="17" max="17"/>'
        '</cols>';
  }

  String _buildB1SheetViewsXml() {
    return '<sheetViews>'
        '<sheetView tabSelected="1" workbookViewId="0">'
        '<pane ySplit="3" topLeftCell="A4" activePane="bottomLeft" state="frozen"/>'
        '</sheetView>'
        '</sheetViews>';
  }

  String _buildB1ExtraTasksSheetXml(ExcelExportInput input) {
    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln(
      '<row r="1" ht="14" customHeight="1"><c r="A1" s="1" t="inlineStr"><is><t>Tablo 1: B1.1 Temel Bak&#305;m Deneyimi Kay&#305;t Defteri - Ek &#304;&#351;ler</t></is></c></row>',
    );
    rowsBuffer.writeln(_buildB1HeaderRow2Xml());
    rowsBuffer.writeln(_buildB1HeaderRow3Xml());

    var r = 4;
    for (var i = 0; i < input.extraTasks.length; i++) {
      final extra = input.extraTasks[i];
      final supName = extra.supervisorName ??
          input.supervisorNamesById[extra.supervisorId] ??
          '';

      final date = DateFormatter.toExcelDisplay(extra.tarih);
      final loc = _xmlEscape(extra.location.toUpperCase());
      final type = _xmlEscape(extra.acType);
      final reg = _xmlEscape(extra.registration.toUpperCase());
      final maint = _xmlEscape(extra.bakimTipi);
      final hours = extra.sureSaat != null
          ? extra.sureSaat!.toString().replaceAll('.', ',')
          : '';
      final ref = _xmlEscape(extra.kayitRef);
      final sup = _xmlEscape(supName);

      final dX = extra.isTipi == TaskType.removeInstall
          ? '<is><t>x</t></is>'
          : '';
      final eX = extra.isTipi == TaskType.testAdjust
          ? '<is><t>x</t></is>'
          : '';
      final fX =
          extra.isTipi == TaskType.ground ? '<is><t>x</t></is>' : '';
      final gX =
          extra.isTipi == TaskType.inspect ? '<is><t>x</t></is>' : '';
      final hX =
          extra.isTipi == TaskType.repairMel ? '<is><t>x</t></is>' : '';
      final iX = extra.isTipi == TaskType.troubleshoot
          ? '<is><t>x</t></is>'
          : '';

      rowsBuffer.writeln(
        '<row r="$r" ht="21.25" customHeight="1">'
        '<c r="A$r" s="18" t="n"><v>${i + 1}</v></c>'
        '<c r="B$r" s="18" t="inlineStr"><is><t>${_xmlEscape(extra.chapterNo)}</t></is></c>'
        '<c r="C$r" s="19" t="inlineStr"><is><t>${_xmlEscape(extra.aciklama)}</t></is></c>'
        '<c r="D$r" s="18" ${dX.isNotEmpty ? 't="inlineStr">$dX' : 't="n"'}></c>'
        '<c r="E$r" s="18" ${eX.isNotEmpty ? 't="inlineStr">$eX' : 't="n"'}></c>'
        '<c r="F$r" s="18" ${fX.isNotEmpty ? 't="inlineStr">$fX' : 't="n"'}></c>'
        '<c r="G$r" s="18" ${gX.isNotEmpty ? 't="inlineStr">$gX' : 't="n"'}></c>'
        '<c r="H$r" s="18" ${hX.isNotEmpty ? 't="inlineStr">$hX' : 't="n"'}></c>'
        '<c r="I$r" s="18" ${iX.isNotEmpty ? 't="inlineStr">$iX' : 't="n"'}></c>'
        '<c r="J$r" s="20" t="inlineStr"><is><t>$date</t></is></c>'
        '<c r="K$r" s="18" t="inlineStr"><is><t>$loc</t></is></c>'
        '<c r="L$r" s="18" t="inlineStr"><is><t>$type</t></is></c>'
        '<c r="M$r" s="18" t="inlineStr"><is><t>$reg</t></is></c>'
        '<c r="N$r" s="18" t="inlineStr"><is><t>$maint</t></is></c>'
        '<c r="O$r" s="18" t="inlineStr"><is><t>$hours</t></is></c>'
        '<c r="P$r" s="19" t="inlineStr"><is><t>$ref</t></is></c>'
        '<c r="Q$r" s="24" t="inlineStr"><is><t>$sup</t></is></c>'
        '</row>',
      );
      r++;
    }

    return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        '<sheetPr><outlinePr summaryBelow="1" summaryRight="1"/><pageSetUpPr fitToPage="1"/></sheetPr>'
        '<dimension ref="A1:Q${r - 1}"/>'
        '${_buildB1SheetViewsXml()}'
        '${_buildB1ColsXml()}'
        '<sheetData>\n$rowsBuffer</sheetData>'
        '<pageMargins left="0.25" right="0.25" top="0.5" bottom="0.5" header="0.25" footer="0.25"/>'
        '<pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>'
        '<headerFooter><oddFooter>&amp;RTablo 1 / B1.1 Ek &#304;&#351;ler</oddFooter></headerFooter>'
        '</worksheet>';
  }

  /// Section 5.3 Tab 4: Generates Experience `.xlsx` with Cover, Items, and Summary sheets.
  ExcelExportResult generateExperienceExcel(ExperienceExcelExportInput input) {
    final archive = Archive();
    _addUtf8File(archive, '[Content_Types].xml', _buildContentTypesXml());
    _addUtf8File(archive, '_rels/.rels', _buildRootRelsXml());
    _addUtf8File(
      archive,
      'xl/workbook.xml',
      _buildExperienceWorkbookXml(),
    );
    _addUtf8File(
      archive,
      'xl/_rels/workbook.xml.rels',
      _buildWorkbookRelsXml(),
    );
    _addUtf8File(archive, 'xl/styles.xml', _buildStylesXml());

    final ataNameByNo = {
      for (final ch in input.ataChapters) ch.ataNo.padLeft(2, '0'): ch.ad,
    };

    final coverXml = _buildExperienceCoverSheetXml(input);
    final itemsResult = _buildExperienceItemsSheetXml(input, ataNameByNo);
    final summaryXml = _buildExperienceSummarySheetXml(input, ataNameByNo);

    _addUtf8File(archive, 'xl/worksheets/sheet1.xml', coverXml);
    _addUtf8File(archive, 'xl/worksheets/sheet2.xml', itemsResult.xml);
    _addUtf8File(archive, 'xl/worksheets/sheet3.xml', summaryXml);

    final encoded = ZipEncoder().encode(archive);
    final fileName = buildExperienceFileName(
      fullName: input.profile.adSoyad,
      date: input.exportDate,
    );

    return ExcelExportResult(
      bytes: Uint8List.fromList(encoded),
      fileName: fileName,
      exportedTasksCount: input.items.length,
      exportedChaptersCount: itemsResult.chapterCount,
      exportedExtraTasksCount: 0,
    );
  }

  /// Section 5.3 Tab 4:
  /// "Görseller (ZIP): Item görsellerini dosya adında tarih + chapter + tescil olacak şekilde paketler"
  /// e.g. `20261107_ATA32_TC-JNA_main-wheel-change_1.jpg`
  ExcelExportResult generateExperiencePhotosZip({
    required List<ExperienceItemModel> items,
    DateTime? exportDate,
  }) {
    final archive = Archive();
    var photoCount = 0;

    for (final item in items) {
      if (item.photos.isEmpty) continue;
      final dateStr = DateFormatter.toSortableDateStamp(item.date);
      final ataStr = 'ATA${item.ataChapter.padLeft(2, '0')}';
      final regStr = item.registration.trim().isEmpty
          ? 'NOREG'
          : item.registration
              .trim()
              .toUpperCase()
              .replaceAll(RegExp(r'[^A-Z0-9\-]'), '');
      final slugRaw = item.description
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      final slug = slugRaw.isEmpty
          ? item.id
          : (slugRaw.length > 28 ? slugRaw.substring(0, 28) : slugRaw);

      for (var i = 0; i < item.photos.length; i++) {
        final photo = item.photos[i];
        final file = File(photo.path);
        if (!file.existsSync()) continue;
        final ext = p.extension(photo.path).isEmpty
            ? '.jpg'
            : p.extension(photo.path);
        final entryName = '${dateStr}_${ataStr}_${regStr}_${slug}_${i + 1}$ext';
        final bytes = file.readAsBytesSync();
        archive.addFile(ArchiveFile(entryName, bytes.length, bytes));
        photoCount++;
      }
    }

    final now = exportDate ?? DateTime.now();
    final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
    final fileName =
        'STAMP_Experience_Photos_${DateFormatter.toFileStamp(now)}.zip';
    return ExcelExportResult(
      bytes: zipBytes,
      fileName: fileName,
      exportedTasksCount: photoCount,
      exportedChaptersCount: 0,
      exportedExtraTasksCount: 0,
    );
  }

  Future<File> saveToFile(ExcelExportResult result, Directory directory) async {
    if (!directory.existsSync()) {
      directory.createSync(recursive: true);
    }
    final file =
        File('${directory.path}${Platform.pathSeparator}${result.fileName}');
    await file.writeAsBytes(result.bytes, flush: true);
    return file;
  }

  void _addUtf8File(Archive archive, String name, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  static int toExcelSerialDate(DateTime date) {
    final utcDay = DateTime.utc(date.year, date.month, date.day);
    final excelEpoch = DateTime.utc(1899, 12, 30);
    return utcDay.difference(excelEpoch).inDays;
  }

  static String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _buildContentTypesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>''';
  }

  String _buildRootRelsXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';
  }

  String _buildWorkbookXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Cover" sheetId="1" r:id="rId1"/>
    <sheet name="Tasks" sheetId="2" r:id="rId2"/>
    <sheet name="Additional Tasks" sheetId="3" r:id="rId3"/>
  </sheets>
  <definedNames>
    <definedName name="_xlnm.Print_Titles" localSheetId="1">Tasks!\$1:\$1</definedName>
    <definedName name="_xlnm.Print_Titles" localSheetId="2">'Additional Tasks'!\$1:\$1</definedName>
  </definedNames>
</workbook>''';
  }

  String _buildExperienceWorkbookXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Cover" sheetId="1" r:id="rId1"/>
    <sheet name="Items" sheetId="2" r:id="rId2"/>
    <sheet name="Summary" sheetId="3" r:id="rId3"/>
  </sheets>
  <definedNames>
    <definedName name="_xlnm.Print_Titles" localSheetId="1">Items!\$1:\$1</definedName>
    <definedName name="_xlnm.Print_Titles" localSheetId="2">Summary!\$1:\$1</definedName>
  </definedNames>
</workbook>''';
  }

  String _buildWorkbookRelsXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
  <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';
  }

  String _buildStylesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <numFmts count="1">
    <numFmt numFmtId="164" formatCode="dd/mm/yy"/>
  </numFmts>
  <fonts count="6">
    <font><sz val="10"/><name val="Arial"/></font>
    <font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>
    <font><b/><sz val="10"/><color rgb="FF1F2937"/><name val="Arial"/></font>
    <font><sz val="9.5"/><color rgb="FF111827"/><name val="Arial"/></font>
    <font><sz val="8"/><color rgb="FF111827"/><name val="Arial"/></font>
    <font><b/><sz val="15"/><color rgb="FF0F172A"/><name val="Arial"/></font>
  </fonts>
  <fills count="4">
    <fill><patternFill patternType="none"/></fill>
    <fill><patternFill patternType="gray125"/></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FF1E293B"/><bgColor indexed="64"/></patternFill></fill>
    <fill><patternFill patternType="solid"><fgColor rgb="FFD9E1F2"/><bgColor indexed="64"/></patternFill></fill>
  </fills>
  <borders count="2">
    <border><left/><right/><top/><bottom/><diagonal/></border>
    <border>
      <left style="thin"><color rgb="FF64748B"/></left>
      <right style="thin"><color rgb="FF64748B"/></right>
      <top style="thin"><color rgb="FF64748B"/></top>
      <bottom style="thin"><color rgb="FF64748B"/></bottom>
      <diagonal/>
    </border>
  </borders>
  <cellStyleXfs count="1">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>
  </cellStyleXfs>
  <cellXfs count="11">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>
    <xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="center" vertical="center" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="2" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="center" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="3" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="center" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="3" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="center" vertical="center" wrapText="1"/>
    </xf>
    <xf numFmtId="164" fontId="3" fillId="0" borderId="1" xfId="0" applyNumberFormat="1" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="center" vertical="center"/>
    </xf>
    <xf numFmtId="0" fontId="4" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="top" wrapText="1"/>
    </xf>
    <xf numFmtId="0" fontId="5" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1">
      <alignment horizontal="center" vertical="center"/>
    </xf>
    <xf numFmtId="0" fontId="2" fillId="3" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="center"/>
    </xf>
    <xf numFmtId="0" fontId="2" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="center"/>
    </xf>
    <xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyFont="1" applyBorder="1" applyAlignment="1">
      <alignment horizontal="left" vertical="center"/>
    </xf>
  </cellXfs>
</styleSheet>''';
  }

  String _buildCoverSheetXml(ExcelExportInput input) {
    final p = input.profile;
    final t = input.trainingInfo;
    final dobText = p.dogumTarihi != null
        ? DateFormatter.toExcelDisplay(p.dogumTarihi!)
        : '';
    final startText = t.baslangicTarihi != null
        ? DateFormatter.toExcelDisplay(t.baslangicTarihi!)
        : '';
    final endText = t.bitisTarihi != null
        ? DateFormatter.toExcelDisplay(t.bitisTarihi!)
        : '';
    final catTitle = '${input.catalogCode} OJT / EXPERIENCE RECORD FORM';

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <cols>
    <col min="1" max="1" width="6" customWidth="1"/>
    <col min="2" max="2" width="32" customWidth="1"/>
    <col min="3" max="3" width="46" customWidth="1"/>
  </cols>
  <sheetData>
    <row r="2" ht="32" customHeight="1">
      <c r="B2" s="7" t="inlineStr"><is><t>${_xmlEscape(catTitle)}</t></is></c>
      <c r="C2" s="7" t="inlineStr"><is><t></t></is></c>
    </row>
    <row r="4" ht="24" customHeight="1">
      <c r="B4" s="8" t="inlineStr"><is><t>TRAINEE INFORMATION</t></is></c>
      <c r="C4" s="8" t="inlineStr"><is><t></t></is></c>
    </row>
    <row r="5" ht="22" customHeight="1">
      <c r="B5" s="9" t="inlineStr"><is><t>Name / Surname</t></is></c>
      <c r="C5" s="10" t="inlineStr"><is><t>${_xmlEscape(p.adSoyad)}</t></is></c>
    </row>
    <row r="6" ht="22" customHeight="1">
      <c r="B6" s="9" t="inlineStr"><is><t>Date of Birth (DD/MM/YY)</t></is></c>
      <c r="C6" s="10" t="inlineStr"><is><t>${_xmlEscape(dobText)}</t></is></c>
    </row>
    <row r="7" ht="22" customHeight="1">
      <c r="B7" s="9" t="inlineStr"><is><t>Licence No</t></is></c>
      <c r="C7" s="10" t="inlineStr"><is><t>${_xmlEscape(p.lisansNo)}</t></is></c>
    </row>
    <row r="8" ht="22" customHeight="1">
      <c r="B8" s="9" t="inlineStr"><is><t>Licence Category</t></is></c>
      <c r="C8" s="10" t="inlineStr"><is><t>${_xmlEscape(p.lisansKategorisi)}</t></is></c>
    </row>
    <row r="10" ht="24" customHeight="1">
      <c r="B10" s="8" t="inlineStr"><is><t>MAINTENANCE ORGANIZATION INFORMATION</t></is></c>
      <c r="C10" s="8" t="inlineStr"><is><t></t></is></c>
    </row>
    <row r="11" ht="22" customHeight="1">
      <c r="B11" s="9" t="inlineStr"><is><t>Maintenance Organization</t></is></c>
      <c r="C11" s="10" t="inlineStr"><is><t>${_xmlEscape(t.kurulus)}</t></is></c>
    </row>
    <row r="12" ht="22" customHeight="1">
      <c r="B12" s="9" t="inlineStr"><is><t>Approval No</t></is></c>
      <c r="C12" s="10" t="inlineStr"><is><t>${_xmlEscape(t.onayNo)}</t></is></c>
    </row>
    <row r="13" ht="22" customHeight="1">
      <c r="B13" s="9" t="inlineStr"><is><t>Location</t></is></c>
      <c r="C13" s="10" t="inlineStr"><is><t>${_xmlEscape(t.location.toUpperCase())}</t></is></c>
    </row>
    <row r="14" ht="22" customHeight="1">
      <c r="B14" s="9" t="inlineStr"><is><t>Training Start Date (DD/MM/YY)</t></is></c>
      <c r="C14" s="10" t="inlineStr"><is><t>${_xmlEscape(startText)}</t></is></c>
    </row>
    <row r="15" ht="22" customHeight="1">
      <c r="B15" s="9" t="inlineStr"><is><t>Training End Date (DD/MM/YY)</t></is></c>
      <c r="C15" s="10" t="inlineStr"><is><t>${_xmlEscape(endText)}</t></is></c>
    </row>
  </sheetData>
  <mergeCells count="3">
    <mergeCell ref="B2:C2"/>
    <mergeCell ref="B4:C4"/>
    <mergeCell ref="B10:C10"/>
  </mergeCells>
  <pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>
  <pageSetup paperSize="9" orientation="landscape"/>
  <headerFooter>
    <oddHeader>&amp;C&amp;&quot;Arial,Bold&quot;&amp;11${_xmlEscape(input.catalogCode)} OJT RECORD FORM</oddHeader>
    <oddFooter>&amp;RPage &amp;P / &amp;N</oddFooter>
  </headerFooter>
</worksheet>''';
  }

  ({String xml, int exportedTaskCount, int exportedChapterCount})
      _buildTasksSheetXml(
    ExcelExportInput input, {
    Map<String, EntryModel>? activeByTaskId,
  }) {
    final entriesMap = activeByTaskId ?? const <String, EntryModel>{};
    final tasksByChapterId = <String, List<TaskModel>>{};
    for (final t in input.tasks) {
      tasksByChapterId.putIfAbsent(t.chapterId, () => []).add(t);
    }
    for (final list in tasksByChapterId.values) {
      list.sort((a, b) => a.no.compareTo(b.no));
    }

    final sortedChapters = [...input.chapters]
      ..sort((a, b) => a.sira.compareTo(b.sira));

    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln(_buildTaskTableHeaderRowXml(1));

    var currentRow = 2;
    var exportedTasksCount = 0;
    var exportedChaptersCount = 0;

    for (final ch in sortedChapters) {
      final chTasks = tasksByChapterId[ch.id] ?? const <TaskModel>[];
      final List<TaskModel> tasksToWrite;
      if (input.mode == ExcelExportMode.completedOnly) {
        tasksToWrite =
            chTasks.where((t) => entriesMap.containsKey(t.id)).toList();
        if (tasksToWrite.isEmpty) {
          continue;
        }
      } else {
        tasksToWrite = chTasks;
      }

      exportedChaptersCount++;

      rowsBuffer.writeln(
        _buildChapterHeaderRowXml(currentRow, ch.ataNo, ch.ad),
      );
      currentRow++;

      for (final task in tasksToWrite) {
        final activeEntry = entriesMap[task.id];
        if (activeEntry != null) {
          exportedTasksCount++;
        }
        final supName = activeEntry != null
            ? (activeEntry.supervisorName ??
                input.supervisorNamesById[activeEntry.supervisorId] ??
                '')
            : '';
        final traineeName =
            activeEntry != null ? input.profile.adSoyad.trim() : '';

        rowsBuffer.writeln(
          _buildTaskDataRowXml(
            rowNumber: currentRow,
            no: task.no,
            chapterCellText: '',
            taskDescription: task.aciklama,
            isLongTask: task.uzunMu,
            date: activeEntry?.tarih,
            location: activeEntry?.location ?? '',
            acType: activeEntry?.acType ?? '',
            registration: activeEntry?.registration ?? '',
            recordRef: activeEntry?.kayitRef ?? '',
            traineeName: traineeName,
            supervisorName: supName,
          ),
        );
        currentRow++;
      }
    }

    final xml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  ${_buildTaskColumnsXml()}
  <sheetData>
$rowsBuffer  </sheetData>
  <pageMargins left="0.35" right="0.35" top="0.6" bottom="0.6" header="0.25" footer="0.25"/>
  <pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>
  <headerFooter>
    <oddHeader>&amp;C&amp;&quot;Arial,Bold&quot;&amp;11${_xmlEscape(input.catalogCode)} OJT RECORD FORM</oddHeader>
    <oddFooter>&amp;RPage &amp;P / &amp;N</oddFooter>
  </headerFooter>
</worksheet>''';

    return (
      xml: xml,
      exportedTaskCount: exportedTasksCount,
      exportedChapterCount: exportedChaptersCount,
    );
  }

  String _buildAdditionalTasksSheetXml(ExcelExportInput input) {
    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln(_buildTaskTableHeaderRowXml(1));

    final totalRows =
        input.extraTasks.length > 40 ? input.extraTasks.length : 40;

    for (var i = 0; i < totalRows; i++) {
      final rowNum = i + 2;
      final extra = i < input.extraTasks.length ? input.extraTasks[i] : null;
      final supName = extra != null
          ? (extra.supervisorName ??
              input.supervisorNamesById[extra.supervisorId] ??
              '')
          : '';
      final traineeName = extra != null ? input.profile.adSoyad.trim() : '';

      rowsBuffer.writeln(
        _buildTaskDataRowXml(
          rowNumber: rowNum,
          no: i + 1,
          chapterCellText: extra != null ? '${extra.chapterNo}-00' : '',
          taskDescription: extra?.aciklama ?? '',
          isLongTask: (extra?.aciklama.length ?? 0) > 52,
          date: extra?.tarih,
          location: extra?.location ?? '',
          acType: extra?.acType ?? '',
          registration: extra?.registration ?? '',
          recordRef: extra?.kayitRef ?? '',
          traineeName: traineeName,
          supervisorName: supName,
        ),
      );
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  ${_buildTaskColumnsXml()}
  <sheetData>
$rowsBuffer  </sheetData>
  <pageMargins left="0.35" right="0.35" top="0.6" bottom="0.6" header="0.25" footer="0.25"/>
  <pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>
  <headerFooter>
    <oddHeader>&amp;C&amp;&quot;Arial,Bold&quot;&amp;11${_xmlEscape(input.catalogCode)} OJT RECORD FORM - ADDITIONAL TASKS</oddHeader>
    <oddFooter>&amp;RPage &amp;P / &amp;N</oddFooter>
  </headerFooter>
</worksheet>''';
  }

  String _buildExperienceCoverSheetXml(ExperienceExcelExportInput input) {
    final p = input.profile;
    String dateRangeText = '-';
    if (input.items.isNotEmpty) {
      final sortedByDate = [...input.items]
        ..sort((a, b) => a.date.compareTo(b.date));
      final first = DateFormatter.toExcelDisplay(sortedByDate.first.date);
      final last = DateFormatter.toExcelDisplay(sortedByDate.last.date);
      dateRangeText = '$first - $last';
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <cols>
    <col min="1" max="1" width="6" customWidth="1"/>
    <col min="2" max="2" width="32" customWidth="1"/>
    <col min="3" max="3" width="46" customWidth="1"/>
  </cols>
  <sheetData>
    <row r="2" ht="32" customHeight="1">
      <c r="B2" s="7" t="inlineStr"><is><t>STAMP - AIRCRAFT MAINTENANCE EXPERIENCE RECORD</t></is></c>
      <c r="C2" s="7" t="inlineStr"><is><t></t></is></c>
    </row>
    <row r="4" ht="24" customHeight="1">
      <c r="B4" s="8" t="inlineStr"><is><t>TECHNICIAN &amp; SUMMARY INFORMATION</t></is></c>
      <c r="C4" s="8" t="inlineStr"><is><t></t></is></c>
    </row>
    <row r="5" ht="22" customHeight="1">
      <c r="B5" s="9" t="inlineStr"><is><t>Name / Surname</t></is></c>
      <c r="C5" s="10" t="inlineStr"><is><t>${_xmlEscape(p.adSoyad)}</t></is></c>
    </row>
    <row r="6" ht="22" customHeight="1">
      <c r="B6" s="9" t="inlineStr"><is><t>Licence No</t></is></c>
      <c r="C6" s="10" t="inlineStr"><is><t>${_xmlEscape(p.lisansNo)}</t></is></c>
    </row>
    <row r="7" ht="22" customHeight="1">
      <c r="B7" s="9" t="inlineStr"><is><t>Licence Category</t></is></c>
      <c r="C7" s="10" t="inlineStr"><is><t>${_xmlEscape(p.lisansKategorisi)}</t></is></c>
    </row>
    <row r="8" ht="22" customHeight="1">
      <c r="B8" s="9" t="inlineStr"><is><t>Date Range (DD/MM/YY)</t></is></c>
      <c r="C8" s="10" t="inlineStr"><is><t>${_xmlEscape(dateRangeText)}</t></is></c>
    </row>
    <row r="9" ht="22" customHeight="1">
      <c r="B9" s="9" t="inlineStr"><is><t>Total Items</t></is></c>
      <c r="C9" s="10"><v>${input.items.length}</v></c>
    </row>
  </sheetData>
  <mergeCells count="2">
    <mergeCell ref="B2:C2"/>
    <mergeCell ref="B4:C4"/>
  </mergeCells>
  <pageMargins left="0.5" right="0.5" top="0.6" bottom="0.6" header="0.3" footer="0.3"/>
  <pageSetup paperSize="9" orientation="landscape"/>
</worksheet>''';
  }

  /// Section 5.3 Tab 4:
  /// Items columns: No, ATA Ch., Task Description, Date, Location, A/C Type, Registration, Maintenance Record Ref., Duration, Supervisor (Sign & Stamp).
  ({String xml, int chapterCount}) _buildExperienceItemsSheetXml(
    ExperienceExcelExportInput input,
    Map<String, String> ataNameByNo,
  ) {
    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln('''    <row r="1" ht="28" customHeight="1">
      <c r="A1" s="1" t="inlineStr"><is><t>No</t></is></c>
      <c r="B1" s="1" t="inlineStr"><is><t>ATA Ch.</t></is></c>
      <c r="C1" s="1" t="inlineStr"><is><t>Task Description</t></is></c>
      <c r="D1" s="1" t="inlineStr"><is><t>Date (DD/MM/YY)</t></is></c>
      <c r="E1" s="1" t="inlineStr"><is><t>Location</t></is></c>
      <c r="F1" s="1" t="inlineStr"><is><t>A/C Type</t></is></c>
      <c r="G1" s="1" t="inlineStr"><is><t>Registration</t></is></c>
      <c r="H1" s="1" t="inlineStr"><is><t>Maintenance Record Ref.</t></is></c>
      <c r="I1" s="1" t="inlineStr"><is><t>Duration</t></is></c>
      <c r="J1" s="1" t="inlineStr"><is><t>Supervisor (Sign &amp; Stamp)</t></is></c>
    </row>''');

    var currentRow = 2;
    var itemNo = 1;
    final chaptersSeen = <String>{};

    if (input.sortMode == ExperienceExcelSortMode.byChapter) {
      final byAta = <String, List<ExperienceItemModel>>{};
      for (final item in input.items) {
        final key = item.ataChapter.padLeft(2, '0');
        byAta.putIfAbsent(key, () => []).add(item);
      }
      final sortedAtas = byAta.keys.toList()..sort();

      for (final ata in sortedAtas) {
        chaptersSeen.add(ata);
        final chName = ataNameByNo[ata] ?? 'ATA $ata';
        rowsBuffer.writeln(_buildChapterHeaderRowXml(currentRow, ata, chName));
        currentRow++;

        final list = byAta[ata]!..sort((a, b) => a.date.compareTo(b.date));
        for (final item in list) {
          rowsBuffer.writeln(
            _buildExperienceItemRowXml(
              rowNumber: currentRow,
              no: itemNo,
              item: item,
              supervisorName: item.supervisorName ??
                  input.supervisorNamesById[item.supervisorId] ??
                  '',
            ),
          );
          currentRow++;
          itemNo++;
        }
      }
    } else {
      final sorted = [...input.items]..sort((a, b) => a.date.compareTo(b.date));
      for (final item in sorted) {
        chaptersSeen.add(item.ataChapter.padLeft(2, '0'));
        rowsBuffer.writeln(
          _buildExperienceItemRowXml(
            rowNumber: currentRow,
            no: itemNo,
            item: item,
            supervisorName: item.supervisorName ??
                input.supervisorNamesById[item.supervisorId] ??
                '',
          ),
        );
        currentRow++;
        itemNo++;
      }
    }

    final xml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  ${_buildTaskColumnsXml()}
  <sheetData>
$rowsBuffer  </sheetData>
  <pageMargins left="0.35" right="0.35" top="0.6" bottom="0.6" header="0.25" footer="0.25"/>
  <pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/>
  <headerFooter>
    <oddHeader>&amp;C&amp;&quot;Arial,Bold&quot;&amp;11STAMP EXPERIENCE RECORD</oddHeader>
    <oddFooter>&amp;RPage &amp;P / &amp;N</oddFooter>
  </headerFooter>
</worksheet>''';

    return (xml: xml, chapterCount: chaptersSeen.length);
  }

  String _buildExperienceItemRowXml({
    required int rowNumber,
    required int no,
    required ExperienceItemModel item,
    required String supervisorName,
  }) {
    final rowHeight = item.description.length > 52 ? 46 : 34;
    final dateSerial = toExcelSerialDate(item.date);
    final durStr = item.durationHours != null
        ? (item.durationHours! % 1 == 0
            ? item.durationHours!.toInt().toString()
            : item.durationHours!.toStringAsFixed(1))
        : '';

    return '''    <row r="$rowNumber" ht="$rowHeight" customHeight="1">
      <c r="A$rowNumber" s="4"><v>$no</v></c>
      <c r="B$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape('${item.ataChapter.padLeft(2, '0')}-00')}</t></is></c>
      <c r="C$rowNumber" s="3" t="inlineStr"><is><t>${_xmlEscape(item.description)}</t></is></c>
      <c r="D$rowNumber" s="5"><v>$dateSerial</v></c>
      <c r="E$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(item.location)}</t></is></c>
      <c r="F$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(item.acType)}</t></is></c>
      <c r="G$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(item.registration)}</t></is></c>
      <c r="H$rowNumber" s="3" t="inlineStr"><is><t>${_xmlEscape(item.recordRef)}</t></is></c>
      <c r="I$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(durStr)}</t></is></c>
      <c r="J$rowNumber" s="6" t="inlineStr"><is><t>${_xmlEscape(supervisorName)}</t></is></c>
    </row>''';
  }

  String _buildExperienceSummarySheetXml(
    ExperienceExcelExportInput input,
    Map<String, String> ataNameByNo,
  ) {
    final countsByAta = <String, int>{};
    for (final item in input.items) {
      final ata = item.ataChapter.padLeft(2, '0');
      countsByAta[ata] = (countsByAta[ata] ?? 0) + 1;
    }
    final sortedAtas = countsByAta.keys.toList()..sort();

    final rowsBuffer = StringBuffer();
    rowsBuffer.writeln('''    <row r="1" ht="26" customHeight="1">
      <c r="A1" s="1" t="inlineStr"><is><t>ATA Chapter</t></is></c>
      <c r="B1" s="1" t="inlineStr"><is><t>Chapter Name</t></is></c>
      <c r="C1" s="1" t="inlineStr"><is><t>Item Count</t></is></c>
    </row>''');

    var r = 2;
    for (final ata in sortedAtas) {
      final name = ataNameByNo[ata] ?? 'ATA $ata';
      final cnt = countsByAta[ata]!;
      rowsBuffer.writeln('''    <row r="$r" ht="22" customHeight="1">
      <c r="A$r" s="4" t="inlineStr"><is><t>${_xmlEscape(ata)}</t></is></c>
      <c r="B$r" s="3" t="inlineStr"><is><t>${_xmlEscape(name)}</t></is></c>
      <c r="C$r" s="4"><v>$cnt</v></c>
    </row>''');
      r++;
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <cols>
    <col min="1" max="1" width="16" customWidth="1"/>
    <col min="2" max="2" width="44" customWidth="1"/>
    <col min="3" max="3" width="16" customWidth="1"/>
  </cols>
  <sheetData>
$rowsBuffer  </sheetData>
</worksheet>''';
  }

  String _buildTaskColumnsXml() {
    return '''<cols>
    <col min="1" max="1" width="5" customWidth="1"/>
    <col min="2" max="2" width="11" customWidth="1"/>
    <col min="3" max="3" width="44" customWidth="1"/>
    <col min="4" max="4" width="12" customWidth="1"/>
    <col min="5" max="5" width="9" customWidth="1"/>
    <col min="6" max="6" width="13" customWidth="1"/>
    <col min="7" max="7" width="13" customWidth="1"/>
    <col min="8" max="8" width="22" customWidth="1"/>
    <col min="9" max="9" width="22" customWidth="1"/>
    <col min="10" max="10" width="24" customWidth="1"/>
  </cols>''';
  }

  String _buildTaskTableHeaderRowXml(int r) {
    return '''    <row r="$r" ht="28" customHeight="1">
      <c r="A$r" s="1" t="inlineStr"><is><t>No</t></is></c>
      <c r="B$r" s="1" t="inlineStr"><is><t>Chapter No</t></is></c>
      <c r="C$r" s="1" t="inlineStr"><is><t>Task</t></is></c>
      <c r="D$r" s="1" t="inlineStr"><is><t>Date (DD/MM/YY)</t></is></c>
      <c r="E$r" s="1" t="inlineStr"><is><t>Location</t></is></c>
      <c r="F$r" s="1" t="inlineStr"><is><t>A/C Type</t></is></c>
      <c r="G$r" s="1" t="inlineStr"><is><t>Registration</t></is></c>
      <c r="H$r" s="1" t="inlineStr"><is><t>Maintenance Record Reference</t></is></c>
      <c r="I$r" s="1" t="inlineStr"><is><t>Trainee Name &amp; Signature</t></is></c>
      <c r="J$r" s="1" t="inlineStr"><is><t>Supervisor (Sign &amp; Stamp)</t></is></c>
    </row>''';
  }

  String _buildChapterHeaderRowXml(int r, String ataNo, String chapterName) {
    return '''    <row r="$r" ht="24" customHeight="1">
      <c r="A$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="B$r" s="2" t="inlineStr"><is><t>${_xmlEscape('$ataNo-00')}</t></is></c>
      <c r="C$r" s="2" t="inlineStr"><is><t>${_xmlEscape('ATA $ataNo - $chapterName')}</t></is></c>
      <c r="D$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="E$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="F$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="G$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="H$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="I$r" s="2" t="inlineStr"><is><t></t></is></c>
      <c r="J$r" s="2" t="inlineStr"><is><t></t></is></c>
    </row>''';
  }

  String _buildTaskDataRowXml({
    required int rowNumber,
    required int no,
    required String chapterCellText,
    required String taskDescription,
    required bool isLongTask,
    required DateTime? date,
    required String location,
    required String acType,
    required String registration,
    required String recordRef,
    required String traineeName,
    required String supervisorName,
  }) {
    final rowHeight = isLongTask ? 46 : 34;
    final dateCell = date != null
        ? '<c r="D$rowNumber" s="5"><v>${toExcelSerialDate(date)}</v></c>'
        : '<c r="D$rowNumber" s="5" t="inlineStr"><is><t></t></is></c>';

    final normalizedRef =
        recordRef.trim().split(RegExp(r'\r?\n')).take(2).join('\n');

    return '''    <row r="$rowNumber" ht="$rowHeight" customHeight="1">
      <c r="A$rowNumber" s="4"><v>$no</v></c>
      <c r="B$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(chapterCellText)}</t></is></c>
      <c r="C$rowNumber" s="3" t="inlineStr"><is><t>${_xmlEscape(taskDescription)}</t></is></c>
      $dateCell
      <c r="E$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(location.trim().toUpperCase())}</t></is></c>
      <c r="F$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(acType.trim())}</t></is></c>
      <c r="G$rowNumber" s="4" t="inlineStr"><is><t>${_xmlEscape(registration.trim().toUpperCase())}</t></is></c>
      <c r="H$rowNumber" s="3" t="inlineStr"><is><t>${_xmlEscape(normalizedRef)}</t></is></c>
      <c r="I$rowNumber" s="6" t="inlineStr"><is><t>${_xmlEscape(traineeName)}</t></is></c>
      <c r="J$rowNumber" s="6" t="inlineStr"><is><t>${_xmlEscape(supervisorName)}</t></is></c>
    </row>''';
  }

  // ===========================================================================
  // FOLLOW-UP (ARIZA DEFTERİ) EXCEL DIŞA AKTARMA (FAZ 6)
  // ===========================================================================

  Future<ExcelExportResult> exportFollowUpNotesExcel({
    required List<FollowUpNoteModel> notes,
    bool hideRegistrations = false,
    bool isTr = true,
  }) {
    return Isolate.run(() {
      final archive = Archive();
    _addUtf8File(
      archive,
      '[Content_Types].xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  <Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>
</Types>''',
    );
    _addUtf8File(archive, '_rels/.rels', _buildRootRelsXml());
    _addUtf8File(
      archive,
      'xl/workbook.xml',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
          xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Follow-Up" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>''',
    );
    _addUtf8File(
      archive,
      'xl/_rels/workbook.xml.rels',
      '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
  <Relationship Id="rId5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>
</Relationships>''',
    );
    _addUtf8File(archive, 'xl/styles.xml', _buildStylesXml());

    final sharedStrings = <String>[];
    void recordShared(String s) {
      if (s.isNotEmpty) sharedStrings.add(s);
    }

    final rows = StringBuffer();
    rows.writeln('''    <row r="1" ht="28" customHeight="1">
      <c r="A1" s="1" t="inlineStr"><is><t>No</t></is></c>
      <c r="B1" s="1" t="inlineStr"><is><t>${isTr ? "Başlık" : "Title"}</t></is></c>
      <c r="C1" s="1" t="inlineStr"><is><t>${isTr ? "Tür" : "Type"}</t></is></c>
      <c r="D1" s="1" t="inlineStr"><is><t>${isTr ? "Durum" : "Status"}</t></is></c>
      <c r="E1" s="1" t="inlineStr"><is><t>${isTr ? "Tarih" : "Date"}</t></is></c>
      <c r="F1" s="1" t="inlineStr"><is><t>ATA</t></is></c>
      <c r="G1" s="1" t="inlineStr"><is><t>${isTr ? "Uçak Tipi" : "A/C Type"}</t></is></c>
      <c r="H1" s="1" t="inlineStr"><is><t>${isTr ? "Tescil" : "Registration"}</t></is></c>
      <c r="I1" s="1" t="inlineStr"><is><t>${isTr ? "İstasyon" : "Station"}</t></is></c>
      <c r="J1" s="1" t="inlineStr"><is><t>${isTr ? "Arıza Mesajı" : "Fault Message"}</t></is></c>
      <c r="K1" s="1" t="inlineStr"><is><t>${isTr ? "Belirti" : "Symptom"}</t></is></c>
      <c r="L1" s="1" t="inlineStr"><is><t>${isTr ? "Neden" : "Cause"}</t></is></c>
      <c r="M1" s="1" t="inlineStr"><is><t>${isTr ? "Çözüm" : "Solution"}</t></is></c>
      <c r="N1" s="1" t="inlineStr"><is><t>${isTr ? "Referanslar" : "References"}</t></is></c>
      <c r="O1" s="1" t="inlineStr"><is><t>${isTr ? "Parçalar" : "Parts"}</t></is></c>
      <c r="P1" s="1" t="inlineStr"><is><t>${isTr ? "Etiketler" : "Tags"}</t></is></c>
    </row>''');

    for (var i = 0; i < notes.length; i++) {
      final n = notes[i];
      final r = i + 2;
      String clean(String s) => PdfExportService.redactRegistrations(
            s,
            hideRegistrations: hideRegistrations,
            explicitReg: n.registration,
          );
      final titleText = clean(n.title);
      final regText = hideRegistrations ? '' : n.registration;
      final faultText = clean(n.faultMessages.join(', '));
      final symptomText = clean(n.symptom);
      final causeText = clean(n.cause);
      final solutionText = clean(n.solution);
      recordShared(titleText);
      recordShared(regText);
      recordShared(faultText);
      recordShared(symptomText);
      recordShared(causeText);
      recordShared(solutionText);

      final statusText = n.noteType == FollowUpNoteType.fault
          ? n.status.label(isTr: isTr)
          : '-';

      rows.writeln('''    <row r="$r" ht="34" customHeight="1">
      <c r="A$r" s="4"><v>${i + 1}</v></c>
      <c r="B$r" s="3" t="inlineStr"><is><t>${_xmlEscape(titleText)}</t></is></c>
      <c r="C$r" s="4" t="inlineStr"><is><t>${_xmlEscape(n.noteType.label(isTr: isTr))}</t></is></c>
      <c r="D$r" s="4" t="inlineStr"><is><t>${_xmlEscape(statusText)}</t></is></c>
      <c r="E$r" s="4" t="inlineStr"><is><t>${_xmlEscape(DateFormatter.toUiDate(n.date))}</t></is></c>
      <c r="F$r" s="4" t="inlineStr"><is><t>${_xmlEscape(n.ataChapter)}</t></is></c>
      <c r="G$r" s="4" t="inlineStr"><is><t>${_xmlEscape(n.acType)}</t></is></c>
      <c r="H$r" s="4" t="inlineStr"><is><t>${_xmlEscape(regText)}</t></is></c>
      <c r="I$r" s="4" t="inlineStr"><is><t>${_xmlEscape(n.station)}</t></is></c>
      <c r="J$r" s="3" t="inlineStr"><is><t>${_xmlEscape(faultText)}</t></is></c>
      <c r="K$r" s="3" t="inlineStr"><is><t>${_xmlEscape(symptomText)}</t></is></c>
      <c r="L$r" s="3" t="inlineStr"><is><t>${_xmlEscape(causeText)}</t></is></c>
      <c r="M$r" s="3" t="inlineStr"><is><t>${_xmlEscape(solutionText)}</t></is></c>
      <c r="N$r" s="3" t="inlineStr"><is><t>${_xmlEscape(n.references.map((e) => e.display).join(", "))}</t></is></c>
      <c r="O$r" s="3" t="inlineStr"><is><t>${_xmlEscape(n.parts.map((e) => e.display).join(", "))}</t></is></c>
      <c r="P$r" s="3" t="inlineStr"><is><t>${_xmlEscape(n.tags.map((t) => "#$t").join(" "))}</t></is></c>
    </row>''');
    }

    final sharedBuf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..writeln(
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="${sharedStrings.length}" uniqueCount="${sharedStrings.length}">',
      );
    for (final s in sharedStrings) {
      sharedBuf.writeln('  <si><t>${_xmlEscape(s)}</t></si>');
    }
    sharedBuf.writeln('</sst>');
    _addUtf8File(archive, 'xl/sharedStrings.xml', sharedBuf.toString());

    final sheetXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
$rows  </sheetData>
</worksheet>''';
    _addUtf8File(archive, 'xl/worksheets/sheet1.xml', sheetXml);

    final encoded = ZipEncoder().encode(archive);
    final stamp = DateFormatter.toFileStamp(DateTime.now());
    return ExcelExportResult(
      bytes: Uint8List.fromList(encoded),
      fileName: 'STAMP_FollowUp_$stamp.xlsx',
      exportedTasksCount: notes.length,
      exportedChaptersCount: 0,
      exportedExtraTasksCount: 0,
    );
    });
  }
}
