import '../../domain/models/logbook_models.dart';
import 'turkish_search.dart';

/// Rapor 4 Böl. 4.2: Hızlı seçim (Lookups) ve onaylayıcı havuzlarını
/// sütun başlığı, gürültü ve format dışı değerlerden koruyan temizleyici.
class LookupSanitizer {
  static const int maxQuickPickItems = 5;

  static const Set<String> _exactBlacklistedNormalized = {
    'chapter name',
    'chapter',
    'ata',
    'ata chapter',
    'section',
    'bolum',
    'date',
    'tarih',
    'completion date',
    'islem tarihi',
    'date of birth',
    'dogum tarihi',
    'license no',
    'licence no',
    'lisans no',
    'license',
    'licence',
    'lisans',
    'license category',
    'licence category',
    'location',
    'station',
    'istasyon',
    'meydan',
    'yer',
    'loc',
    'stn',
    'registration',
    'a/c reg',
    'ac reg',
    'reg',
    'tescil',
    'tail',
    'tail no',
    'aircraft reg',
    'aircraft registration',
    'a/c type',
    'ac type',
    'aircraft type',
    'ac model',
    'a/c model',
    'ucak tipi',
    'ucak modeli',
    'type',
    'model',
    'task',
    'task description',
    'basic maintenance task',
    'description',
    'aciklama',
    'is aciklamasi',
    'yapilan is',
    'supervisor',
    'onaylayici',
    'approver',
    'certifying staff',
    'certifying',
    'inspector',
    'assessor',
    'trainer',
    'trainee',
    'no',
    'no.',
    'item',
    'item no',
    'sira',
    'sira no',
    'page',
    'sayfa',
    'sign',
    'signature',
    'imza',
    'stamp',
    'muhur',
    'seal',
    'sign/stamp',
    'signature/stamp',
    'imza/muhur',
    'ref',
    'ref no',
    'reference',
    'record ref',
    'record reference',
    'maintenance record',
    'maintenance record reference',
    'work order',
    'wo',
    'w/o',
    'kayit ref',
    'referans',
    'duration',
    'hours',
    'hour',
    'm/h',
    'mh',
    'sure',
    'saat',
    'man hour',
    'man hours',
    'maintenance',
    'maintenance type',
    'type of maintenance',
    'bakim tipi',
    'line',
    'base',
    'name',
    'surname',
    'name / surname',
    'name/surname',
    'ad soyad',
    'ad/soyad',
    'full name',
    'organization',
    'maintenance organization',
    'approval no',
    'notes',
    'note',
    'not',
    'remarks',
    'status',
    'durum',
    'nil',
    'n/a',
    'na',
    'none',
    'null',
    '-',
    '--',
  };

  static const List<String> _blacklistedSubstrings = [
    'chapter name',
    'license no',
    'licence no',
    'lisans no',
    'task description',
    'maintenance record',
    'dd/mm',
    'mm/dd',
    'yyyy',
    'table of contents',
  ];

  static final RegExp _spacesRegex = RegExp(r'\s+');
  static final RegExp _dateLikeRegex =
      RegExp(r'^\d{1,4}[./\-]\d{1,2}[./\-]\d{1,4}$');
  static final RegExp _locationRegex =
      RegExp(r'^(?=(?:.*[A-Z]){2})[A-Z0-9]{2,4}$');
  static final RegExp _registrationRegex =
      RegExp(r'^(?=.*[A-Z])[A-Z0-9][A-Z0-9\-]{1,10}[A-Z0-9]$');
  static final RegExp _acTypeRegex =
      RegExp(r'^(?=.*[A-Za-z])[A-Za-z0-9][A-Za-z0-9\-\s/\.]{0,18}[A-Za-z0-9]$');
  static final RegExp _letterRegex = RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]');

  static String _collapseSpaces(String raw) =>
      raw.trim().replaceAll(_spacesRegex, ' ');

  static bool isBlacklistedHeaderOrNoise(String raw) {
    final trimmed = _collapseSpaces(raw);
    if (trimmed.isEmpty) return true;
    if (raw.contains('\n') || raw.contains('\r') || raw.contains('\t')) {
      return true;
    }
    if (trimmed.contains(':')) return true;

    final norm = TurkishSearch.normalize(trimmed);
    if (norm.isEmpty) return true;
    if (_exactBlacklistedNormalized.contains(norm)) return true;

    for (final sub in _blacklistedSubstrings) {
      if (norm.contains(sub)) return true;
    }

    if (_dateLikeRegex.hasMatch(trimmed)) {
      return true;
    }
    return false;
  }

  static String? sanitizeLocation(String raw) {
    final upper = _collapseSpaces(raw).toUpperCase();
    if (isBlacklistedHeaderOrNoise(upper)) return null;
    if (!_locationRegex.hasMatch(upper)) {
      return null;
    }
    return upper;
  }

  static String? sanitizeRegistration(String raw) {
    final upper = _collapseSpaces(raw).toUpperCase();
    if (isBlacklistedHeaderOrNoise(upper)) return null;
    if (upper.contains(' ')) return null;
    if (!_registrationRegex.hasMatch(upper)) {
      return null;
    }
    return upper;
  }

  static String? sanitizeAcType(String raw) {
    final cleaned = _collapseSpaces(raw);
    if (isBlacklistedHeaderOrNoise(cleaned)) return null;
    if (cleaned.length < 2 || cleaned.length > 20) return null;
    if (cleaned.split(' ').length > 2) return null;
    if (!_acTypeRegex.hasMatch(cleaned)) {
      return null;
    }
    return cleaned;
  }

  static String? sanitizeSupervisorName(String raw) {
    final cleaned = _collapseSpaces(raw);
    if (isBlacklistedHeaderOrNoise(cleaned)) return null;
    if (cleaned.length < 2 || cleaned.length > 60) return null;
    if (_letterRegex.allMatches(cleaned).length < 2) {
      return null;
    }
    return cleaned;
  }

  static String? sanitizeLookup(LookupType type, String raw) {
    return switch (type) {
      LookupType.location => sanitizeLocation(raw),
      LookupType.acType => sanitizeAcType(raw),
      LookupType.registration => sanitizeRegistration(raw),
    };
  }
}
