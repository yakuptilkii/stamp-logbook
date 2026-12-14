enum TaskType {
  removeInstall('remove_install', 'Söküm/Takım', 'D'),
  testAdjust('test_adjust', 'Test/Ayar', 'E'),
  ground('ground', 'Yer işlemleri', 'F'),
  inspect('inspect', 'Kontrol', 'G'),
  repairMel('repair_mel', 'Tamir/MEL', 'H'),
  troubleshoot('troubleshoot', 'Arıza giderme', 'I'),
  none('', '', '');

  final String key;
  final String labelTr;
  final String xlsxCol;

  const TaskType(this.key, this.labelTr, this.xlsxCol);

  String get label => labelTr.isNotEmpty ? labelTr : key;

  // Backward-compatible aliases for legacy code/tests
  static const TaskType inspection = TaskType.inspect;
  static const TaskType servicing = TaskType.ground;
  static const TaskType test = TaskType.testAdjust;
  static const TaskType troubleshooting = TaskType.troubleshoot;

  static TaskType fromString(String? value) {
    if (value == null) return TaskType.none;
    final v = value.trim().toLowerCase();
    if (v.isEmpty) return TaskType.none;
    switch (v) {
      case 'remove_install':
      case 'removeinstall':
      case 'r/i':
      case 'söküm/takım':
      case 'sokum/takim':
        return TaskType.removeInstall;
      case 'test_adjust':
      case 'testadjust':
      case 'test':
      case 'test/ayar':
        return TaskType.testAdjust;
      case 'ground':
      case 'servicing':
      case 'yer işlemleri':
      case 'yer islemleri':
        return TaskType.ground;
      case 'inspect':
      case 'inspection':
      case 'kontrol':
        return TaskType.inspect;
      case 'repair_mel':
      case 'repairmel':
      case 'repair':
      case 'tamir/mel':
        return TaskType.repairMel;
      case 'troubleshoot':
      case 'troubleshooting':
      case 'arıza giderme':
      case 'ariza giderme':
        return TaskType.troubleshoot;
      default:
        for (final t in TaskType.values) {
          if (t.key.toLowerCase() == v ||
              t.labelTr.toLowerCase() == v ||
              t.name.toLowerCase() == v) {
            return t;
          }
        }
        return TaskType.none;
    }
  }
}

class CatalogInfo {
  final String kod; // 'B1' or 'B2'
  final int surum;
  final String ad;
  final String aciklama;
  final bool aktifMi;

  const CatalogInfo({
    required this.kod,
    required this.surum,
    required this.ad,
    required this.aciklama,
    required this.aktifMi,
  });

  factory CatalogInfo.fromMap(Map<String, dynamic> map) {
    return CatalogInfo(
      kod: map['kod'] as String,
      surum: map['surum'] as int,
      ad: (map['ad'] as String?) ?? map['kod'] as String,
      aciklama: (map['aciklama'] as String?) ?? '',
      aktifMi: (map['aktif_mi'] == 1 || map['aktif_mi'] == true),
    );
  }

  Map<String, dynamic> toMap() => {
        'kod': kod,
        'surum': surum,
        'ad': ad,
        'aciklama': aciklama,
        'aktif_mi': aktifMi ? 1 : 0,
      };
}

class ChapterModel {
  final String id;
  final String catalog;
  final String ataNo;
  final String ad;
  final int sira;
  final String? section;

  const ChapterModel({
    required this.id,
    required this.catalog,
    required this.ataNo,
    required this.ad,
    required this.sira,
    this.section,
  });

  String get formattedAta => '$ataNo-00';

  factory ChapterModel.fromMap(Map<String, dynamic> map) {
    return ChapterModel(
      id: map['id'] as String,
      catalog: map['catalog'] as String,
      ataNo: map['ata_no'] as String,
      ad: map['ad'] as String,
      sira: map['sira'] as int,
      section: map['section'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'catalog': catalog,
        'ata_no': ataNo,
        'ad': ad,
        'sira': sira,
        'section': section,
      };
}

class TaskModel {
  final String id;
  final String catalog;
  final String chapterId;
  final int no;
  final String aciklama;
  final bool uzunMu;
  final String ortakAnahtar;
  final TaskType isTipi;
  final int? pdfPage;
  final double? pdfYCenter;
  final int? xlsxRow;

  TaskType get taskType => isTipi;

  const TaskModel({
    required this.id,
    required this.catalog,
    required this.chapterId,
    required this.no,
    required this.aciklama,
    required this.uzunMu,
    required this.ortakAnahtar,
    required this.isTipi,
    this.pdfPage,
    this.pdfYCenter,
    this.xlsxRow,
  });

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      id: map['id'] as String,
      catalog: map['catalog'] as String,
      chapterId: map['chapter_id'] as String,
      no: map['no'] as int,
      aciklama: map['aciklama'] as String,
      uzunMu: map['uzun_mu'] == 1 || map['uzun_mu'] == true,
      ortakAnahtar: (map['ortak_anahtar'] as String?) ?? '',
      isTipi: TaskType.fromString(map['is_tipi'] as String?),
      pdfPage: map['pdf_page'] as int?,
      pdfYCenter: (map['pdf_y_center'] as num?)?.toDouble(),
      xlsxRow: map['xlsx_row'] as int?,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'catalog': catalog,
        'chapter_id': chapterId,
        'no': no,
        'aciklama': aciklama,
        'uzun_mu': uzunMu ? 1 : 0,
        'ortak_anahtar': ortakAnahtar,
        'is_tipi': isTipi.key,
        'pdf_page': pdfPage,
        'pdf_y_center': pdfYCenter,
        'xlsx_row': xlsxRow,
      };
}
