import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../../firebase_options.dart';
import '../repositories/logbook_repository.dart';
import 'document_profile_registry.dart';
import 'excel_import_service.dart';
import 'ocr_service.dart';
import 'photo_service.dart';
import 'task_card_extractor.dart';
import 'task_card_scanner_service.dart';

/// Faz 3: Remote Config ve Pro sürüme hazırlık için iki kademeli ayar yapısı.
class AiScanRemoteConfig {
  final bool aiScanEnabled;
  final String aiModel;
  final int aiPromptVersion;
  final int aiDailyLimit;
  final int aiProDailyLimit;
  final String aiMinAppVersion;
  final String aiSystemPromptOverride;

  const AiScanRemoteConfig({
    this.aiScanEnabled = false,
    this.aiModel = 'gemini-3.5-flash-lite',
    this.aiPromptVersion = 1,
    this.aiDailyLimit = 10,
    this.aiProDailyLimit = 10,
    this.aiMinAppVersion = '1.1.0',
    this.aiSystemPromptOverride = '',
  });

  AiScanRemoteConfig copyWith({
    bool? aiScanEnabled,
    String? aiModel,
    int? aiPromptVersion,
    int? aiDailyLimit,
    int? aiProDailyLimit,
    String? aiMinAppVersion,
    String? aiSystemPromptOverride,
  }) {
    return AiScanRemoteConfig(
      aiScanEnabled: aiScanEnabled ?? this.aiScanEnabled,
      aiModel: aiModel ?? this.aiModel,
      aiPromptVersion: aiPromptVersion ?? this.aiPromptVersion,
      aiDailyLimit: aiDailyLimit ?? this.aiDailyLimit,
      aiProDailyLimit: aiProDailyLimit ?? this.aiProDailyLimit,
      aiMinAppVersion: aiMinAppVersion ?? this.aiMinAppVersion,
      aiSystemPromptOverride:
          aiSystemPromptOverride ?? this.aiSystemPromptOverride,
    );
  }
}

/// Pro sürüme hazırlık: "bu kullanıcı AI ile tarayabilir mi, günde kaç kez"
/// sorusunun tek bir yetki kontrolü noktası.
class AiScanEntitlement {
  final bool isFeatureVisible;
  final bool canScanNow;
  final bool isQuotaExhausted;
  final bool isVersionSupported;
  final int usedToday;
  final int dailyLimit;
  final String? disabledReasonTr;
  final String? disabledReasonEn;

  const AiScanEntitlement({
    required this.isFeatureVisible,
    required this.canScanNow,
    required this.isQuotaExhausted,
    required this.isVersionSupported,
    required this.usedToday,
    required this.dailyLimit,
    this.disabledReasonTr,
    this.disabledReasonEn,
  });

  int get remainingToday =>
      (dailyLimit - usedToday) < 0 ? 0 : (dailyLimit - usedToday);

  String? disabledReason({required bool isTr}) =>
      isTr ? disabledReasonTr : disabledReasonEn;
}

enum AiScanErrorType {
  none,
  cancelled,
  noConsent,
  disabledOrUnsupported,
  quotaExhausted,
  offlineOrNetwork,
  timeout,
  modelRejected,
  invalidSchema,
  firebaseNotConfigured,
}

extension AiScanEntitlementCompat on AiScanEntitlement {
  String? get blockReasonMessage => disabledReasonTr;
}

class AiScanSessionOutcome {
  final AiScanErrorType errorType;
  final String? errorMessageTr;
  final String? errorMessageEn;
  final TaskCardScanSessionResult? session;
  final String? savedPhotoPath;
  final String? displayImagePath;
  final int elapsedMs;

  const AiScanSessionOutcome({
    this.errorType = AiScanErrorType.none,
    this.errorMessageTr,
    this.errorMessageEn,
    this.session,
    this.savedPhotoPath,
    this.displayImagePath,
    this.elapsedMs = 0,
  });

  bool get isSuccess => errorType == AiScanErrorType.none && session != null;

  DocumentExtractionResult? get documentExtraction =>
      session?.documentExtraction;

  String? errorMessage({required bool isTr}) =>
      isTr ? errorMessageTr : errorMessageEn;
}

typedef AiModelRawCaller = Future<String> Function({
  required Uint8List jpegBytes,
  required String modelName,
  required String systemPrompt,
  required String userPrompt,
});

class FirebaseAiScanService {
  static const String currentAppVersion = '1.3.0';
  static const Duration requestTimeout = Duration(seconds: 30);

  final LogbookRepository _repository;
  final PhotoService _photoService;
  final OcrService _ocrService;
  final AiModelRawCaller? _customModelCaller;

  bool _firebaseInitialized = false;
  bool get isFirebaseInitialized => _firebaseInitialized;

  AiScanRemoteConfig _remoteConfig;
  AiScanRemoteConfig get remoteConfig => _remoteConfig;

  FirebaseAiScanService(
    LogbookRepository repository, {
    PhotoService? photoService,
    OcrService? ocrService,
    AiModelRawCaller? customModelCaller,
    AiScanRemoteConfig? initialConfig,
  })  : _repository = repository,
        _photoService = photoService ?? PhotoService(),
        _ocrService = ocrService ?? MlKitOcrService(),
        // ignore: prefer_initializing_formals
        _customModelCaller = customModelCaller,
        _remoteConfig = initialConfig ?? const AiScanRemoteConfig();

  /// Faz 1, Faz 2 & Faz 3: Firebase, App Check (Play Integrity / Debug) ve
  /// Remote Config başlatma. Yapılandırma henüz yoksa çökmek yerine güvenli modda kalır.
  Future<void> initializeFirebaseAndConfig() async {
    try {
      if (Firebase.apps.isEmpty) {
        final opts = DefaultFirebaseOptions.currentPlatformOrNull;
        if (opts != null) {
          await Firebase.initializeApp(options: opts);
        } else {
          await Firebase.initializeApp();
        }
      }
      _firebaseInitialized = Firebase.apps.isNotEmpty;
    } catch (e) {
      _firebaseInitialized = false;
      debugPrint(
        '[STAMP-FIREBASE] Firebase henüz yapılandırılmadı veya çevrimdışı: $e',
      );
    }

    if (_firebaseInitialized) {
      await _configureCrashlytics();

      // Faz 3: Remote Config varsayılanları ve sunucudan okuma
      var appCheckEnabled = false;
      try {
        final rc = FirebaseRemoteConfig.instance;
        await rc.setConfigSettings(
          RemoteConfigSettings(
            fetchTimeout: const Duration(seconds: 10),
            minimumFetchInterval: kDebugMode
                ? const Duration(minutes: 1)
                : const Duration(hours: 12),
          ),
        );
        await rc.setDefaults(const {
          'ai_scan_enabled': true,
          'ai_model': 'gemini-3.5-flash-lite',
          'ai_prompt_version': 1,
          'ai_daily_limit': 10,
          'ai_pro_daily_limit': 100,
          'ai_min_app_version': '1.0.0',
          'ai_system_prompt_override': '',
          'ai_app_check_enabled': false,
        });
        await rc.fetchAndActivate();
        appCheckEnabled = rc.getBool('ai_app_check_enabled');
        final rawModel = rc.getString('ai_model').trim();
        final resolvedModel = (rawModel.isEmpty ||
                rawModel == 'gemini-2.5-flash' ||
                rawModel == 'gemini-2.5-flash-lite')
            ? 'gemini-3.5-flash-lite'
            : rawModel;
        _remoteConfig = AiScanRemoteConfig(
          aiScanEnabled: rc.getBool('ai_scan_enabled'),
          aiModel: resolvedModel,
          aiPromptVersion: rc.getInt('ai_prompt_version') <= 0
              ? 1
              : rc.getInt('ai_prompt_version'),
          aiDailyLimit: rc.getInt('ai_daily_limit') <= 0
              ? 10
              : rc.getInt('ai_daily_limit'),
          aiProDailyLimit: rc.getInt('ai_pro_daily_limit') <= 0
              ? 10
              : rc.getInt('ai_pro_daily_limit'),
          aiMinAppVersion: rc.getString('ai_min_app_version').trim().isEmpty
              ? '1.0.0'
              : rc.getString('ai_min_app_version').trim(),
          aiSystemPromptOverride: rc.getString('ai_system_prompt_override'),
        );
      } catch (e) {
        debugPrint('[STAMP-FIREBASE] Remote Config okuma uyarısı: $e');
        _remoteConfig = _remoteConfig.copyWith(
          aiScanEnabled: true,
          aiModel: 'gemini-3.5-flash-lite',
        );
      }

      // Faz 3: App Check (Play Store dışı sideload APK'larda Play Integrity hatasını önlemek için
      // yalnızca Remote Config 'ai_app_check_enabled' açıkken veya debug modda etkinleştirilir)
      if (appCheckEnabled) {
        try {
          await FirebaseAppCheck.instance.activate(
            providerAndroid: kDebugMode
                ? const AndroidDebugProvider()
                : const AndroidPlayIntegrityProvider(),
            providerApple: kDebugMode
                ? const AppleDebugProvider()
                : const AppleAppAttestWithDeviceCheckFallbackProvider(),
          );
        } catch (e) {
          debugPrint('[STAMP-FIREBASE] App Check başlatma uyarısı: $e');
        }
      }
    }
  }

  /// Firebase Crashlytics yalnızca Android/iOS üzerinde etkinleştirilir;
  /// release derlemelerde yakalanmayan Flutter/Platform hatalarını PII olmadan bildirir.
  Future<void> _configureCrashlytics() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
    try {
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);
      await crashlytics.setCustomKey('app_version', currentAppVersion);
      if (!kDebugMode) {
        FlutterError.onError = (FlutterErrorDetails details) {
          FlutterError.presentError(details);
          unawaited(crashlytics.recordFlutterFatalError(details));
        };
        ui.PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
          unawaited(crashlytics.recordError(error, stack, fatal: true));
          return true;
        };
      }
    } catch (e) {
      debugPrint('[STAMP-FIREBASE] Crashlytics başlatma uyarısı: $e');
    }
  }

  /// Testlerde veya yerel ayarda Remote Config değerlerini güncellemek için.
  void setRemoteConfigForTesting(AiScanRemoteConfig config) {
    _remoteConfig = config;
  }

  /// Ayarlar ekranındaki yerel geliştirici/test anahtarını okur.
  Future<bool> isLocalOverrideEnabled() async {
    final val = await _repository.getSetting('ai_scan_local_override');
    return val == '1' || val == 'true';
  }

  Future<void> setLocalOverrideEnabled(bool enabled) async {
    await _repository.setSetting(
      'ai_scan_local_override',
      enabled ? '1' : '0',
    );
  }

  /// Faz 7: Kullanıcının "AI ile tara" veri paylaşım izni.
  Future<bool> hasUserConsent() async {
    final val = await _repository.getSetting('ai_scan_consent_given');
    return val == '1' || val == 'true';
  }

  Future<void> setUserConsent(bool granted) async {
    await _repository.setSetting(
      'ai_scan_consent_given',
      granted ? '1' : '0',
    );
  }

  /// Pro sürüme hazırlık + Faz 3 + Faz 6:
  /// Tek bir yerde "bu kullanıcı AI ile tarayabilir mi, günde kaç kez?" kontrolü.
  Future<AiScanEntitlement> checkEntitlement({
    bool isProUser = false,
    DateTime? now,
  }) async {
    final localOverride = await isLocalOverrideEnabled();
    final featureEnabled = _remoteConfig.aiScanEnabled || localOverride;
    final versionOk = compareSemver(
          currentAppVersion,
          _remoteConfig.aiMinAppVersion,
        ) >=
        0;

    final limit =
        isProUser ? _remoteConfig.aiProDailyLimit : _remoteConfig.aiDailyLimit;
    final used = await getUsedScansToday(now: now);

    if (!featureEnabled || !versionOk) {
      return AiScanEntitlement(
        isFeatureVisible: false,
        canScanNow: false,
        isQuotaExhausted: false,
        isVersionSupported: versionOk,
        usedToday: used,
        dailyLimit: limit,
        disabledReasonTr: !versionOk
            ? 'AI taraması için uygulamanın güncel sürümü (${_remoteConfig.aiMinAppVersion}+) gerekiyor.'
            : 'AI ile tarama şu anda kapalı.',
        disabledReasonEn: !versionOk
            ? 'App update (${_remoteConfig.aiMinAppVersion}+) is required for AI scan.'
            : 'AI scan is currently disabled.',
      );
    }

    if (used >= limit) {
      return AiScanEntitlement(
        isFeatureVisible: true,
        canScanNow: false,
        isQuotaExhausted: true,
        isVersionSupported: true,
        usedToday: used,
        dailyLimit: limit,
        disabledReasonTr:
            'Günlük AI tarama hakkın doldu. Hızlı tarama ile devam edebilirsin.',
        disabledReasonEn:
            'Your daily AI scan limit is reached. You can continue with Fast scan.',
      );
    }

    return AiScanEntitlement(
      isFeatureVisible: true,
      canScanNow: true,
      isQuotaExhausted: false,
      isVersionSupported: true,
      usedToday: used,
      dailyLimit: limit,
    );
  }

  Future<int> getUsedScansToday({DateTime? now}) async {
    final ref = now ?? DateTime.now();
    final dayKey =
        '${ref.year.toString().padLeft(4, '0')}-${ref.month.toString().padLeft(2, '0')}-${ref.day.toString().padLeft(2, '0')}';
    final savedDay = await _repository.getSetting('ai_daily_scan_date');
    if (savedDay != dayKey) {
      return 0;
    }
    final countRaw = await _repository.getSetting('ai_daily_scan_count');
    return int.tryParse(countRaw ?? '0') ?? 0;
  }

  Future<int> incrementDailyScanCount({DateTime? now}) async {
    final ref = now ?? DateTime.now();
    final dayKey =
        '${ref.year.toString().padLeft(4, '0')}-${ref.month.toString().padLeft(2, '0')}-${ref.day.toString().padLeft(2, '0')}';
    final current = await getUsedScansToday(now: ref);
    final next = current + 1;
    await _repository.setSetting('ai_daily_scan_date', dayKey);
    await _repository.setSetting('ai_daily_scan_count', next.toString());
    return next;
  }

  /// Faz 8: Onay ekranında en çok hangi alanın düzeltildiğini (yalnızca alan adı, içerik değil) sayar.
  Future<void> recordCorrectedFieldNames(List<String> fieldNames) async {
    if (fieldNames.isEmpty) return;
    final raw = await _repository.getSetting('ai_scan_field_correction_counts');
    final counts = <String, int>{};
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          counts[k] = (v as num?)?.toInt() ?? 0;
        });
      } catch (_) {}
    }
    for (final name in fieldNames) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
    await _repository.setSetting(
      'ai_scan_field_correction_counts',
      jsonEncode(counts),
    );
  }

  Future<Map<String, int>> getCorrectedFieldCounts() async {
    final raw = await _repository.getSetting('ai_scan_field_correction_counts');
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in decoded.entries) e.key: (e.value as num?)?.toInt() ?? 0,
      };
    } catch (_) {
      return const {};
    }
  }

  /// Faz 4: Sabit çıktı şeması (`Schema.object`).
  static Schema buildResponseSchema() {
    Schema fieldWithConfidence(String desc) {
      return Schema.object(
        description: desc,
        properties: {
          'value': Schema.string(nullable: true),
          'confidence': Schema.enumString(
            enumValues: const ['high', 'medium', 'low'],
          ),
        },
      );
    }

    return Schema.object(
      description: 'Aviation maintenance ATL or Task Card structured extraction',
      properties: {
        'document_type': Schema.enumString(
          enumValues: const ['ATL', 'TASK_CARD', 'NRC', 'GENERIC'],
        ),
        'record_ref': fieldWithConfidence(
          'Page or card reference, e.g. ATL 4416 or WO-260311',
        ),
        'registration': fieldWithConfidence(
          'Aircraft registration, e.g. TC-MCM',
        ),
        'ac_type': fieldWithConfidence(
          'Aircraft model/type, e.g. A320, A330-300, B737-800',
        ),
        'ignored_blocks': Schema.array(
          items: Schema.string(),
          description:
              'Reasons for skipped item blocks such as NIL, NO DEFECTS, SAME ITEM, or blank blocks',
        ),
        'items': Schema.array(
          items: Schema.object(
            properties: {
              'item_index': Schema.integer(),
              'ata_chapter': fieldWithConfidence('2-digit ATA chapter, e.g. 21'),
              'description': fieldWithConfidence(
                'Corrective action or task work description',
              ),
              'date': fieldWithConfidence(
                'Completion/release date in YYYY-MM-DD format',
              ),
              'station': fieldWithConfidence(
                '3-4 letter IATA/ICAO station code, e.g. IST, AYT, SAW',
              ),
              'approver_stamp': fieldWithConfidence(
                'Release/supervisor stamp code only, e.g. DMO 4239 (never personal names)',
              ),
              'duration_hours': Schema.object(
                properties: {
                  'value': Schema.number(nullable: true),
                  'confidence': Schema.enumString(
                    enumValues: const ['high', 'medium', 'low'],
                  ),
                },
              ),
              'amm_mel_refs': Schema.array(items: Schema.string()),
              'is_handwritten': Schema.boolean(),
              'is_nil_or_empty': Schema.boolean(),
              'is_same_item_ref': Schema.boolean(),
            },
          ),
        ),
      },
    );
  }

  /// Faz 4: Belge bilgisi, kurallar, havacılık sözlüğü, kullanıcı ipuçları ve
  /// 3 örnek içeren sürüm kontrollü sistem talimatı.
  String buildSystemInstruction(ExtractionContext context) {
    if (_remoteConfig.aiSystemPromptOverride.trim().isNotEmpty) {
      return '${_remoteConfig.aiSystemPromptOverride}\n\n${_buildContextHintsSection(context)}';
    }
    return '''
Sen sivil havacılık bakım kayıtlarını (Aircraft Technical Log - ATL, Task Card, EASA NRC) okuyan uzman bir B1/B2 bakım kayıt ayıklayıcısısın (Prompt Sürümü: v${_remoteConfig.aiPromptVersion}).
Yalnızca verilen JSON şemasına uygun yanıt üret.

1. BELGE DÜZENİ BİLGİSİ:
- ATL (Aircraft Technical Log): Üstte uçak tescili (A/C REG), uçak tipi ve sayfa seri numarası (№ 004416, No 007788 vb.) bulunur. Sayfa numarasını baştaki sıfırları atarak "ATL 4416" biçiminde `record_ref` olarak döndür.
- ATL tablosu üç sütundan oluşur: sol sütun "REPORT / DEFECT", orta sütun "CORRECTIVE ACTION / ACTION TAKEN", sağ sütun "RELEASE / CRS / SIGN / STAMP / STATION / DATE".
- ATL sayfasında birden fazla madde bloğu (ITEM 1, ITEM 2, ITEM 3) olabilir. Her madde bloğunu ayrı değerlendir. Açıklama (`description`) için öncelikle CORRECTIVE ACTION (yapılan işlem) metnini al. Tarih, istasyon ve onaylayıcı mührünü (`approver_stamp`) ilgili maddenin RELEASE sütunundan al; uçuş sektörü başlığındaki yanıltıcı uçuş tarihini alma.
- Task Card / Work Order: Kart başlığındaki W/O No veya Task Card No değerini `record_ref`, M/H (Man Hours) değerini `duration_hours`, "/ İŞ TANIMI" veya "TASK DESCRIPTION" altındaki metni `description` olarak al.

2. KESİN KURALLAR:
- Emin olmadığın veya okunamayan alanı ASLA tahmin etme, uydurma; `value: null` ve `confidence: "low"` bırak.
- "SAME ITEM", "SAME AS ITEM 1", "SEE ITEM 1" gibi başka maddeye atıf yapan bloklar için `is_same_item_ref: true` işaretle veya `items` listesine ekleme, `ignored_blocks` içine nedenini yaz.
- Arıza olmayan ("NIL", "NO DEFECTS", "NONE", "VOID") veya yalnızca boş basılı etiketlerden ("P/N On: S/N On:") oluşan bloklar için `is_nil_or_empty: true` işaretle veya `items` listesine ekleme.
- Kaptan adı, teknisyen adı-soyadı gibi KİŞİ ADLARINI ASLA döndürme! Onaylayıcı alanında yalnızca mühür/kaşe kodunu (ör. "DMO 4239", "THY 1842") döndür.
- Tarihi belgede yazdığı gibi oku ve YYYY-MM-DD biçimine çevir; imza/tarih kutusu boşsa `null` bırak.
- El yazısıyla yazılmış alanlarda `is_handwritten: true` döndür.

3. HAVACILIK SÖZLÜĞÜ:
- Kısaltmalar: AMM (Aircraft Maintenance Manual), TSM (Troubleshooting Manual), IPC (Illustrated Parts Catalog), IAW (In Accordance With), MEL (Minimum Equipment List), C/W (Complied With), OPS TEST / OPS CHECK OK, R/I (Removed and Installed), REPL (Replaced), INOP (Inoperative), DEF (Deferred).
- İstasyon kodları: 3-4 harfli IATA/ICAO meydan kodları (IST, SAW, AYT, ESB, ADB, DLM, BJV, TZX, GZT, ADA, FRA, LHR, CDG, AMS).
- Mühür biçimi: 2-4 harf öneki + 3-6 rakam (ör. "DMO 4239", "TT 1045", "B1-2290").

${_buildContextHintsSection(context)}

4. ÖRNEKLER:
- Örnek 1 (ATL-02 — 1. madde NIL, yalnızca 2. madde dolu):
  Girdi: Sayfa No 004416, TC-MCM, A320. ITEM 1: "NIL". ITEM 2: Report "ATA 32 NOSE WHEEL TIRE WORN", Action "NOSE WHEEL REPLACED IAW AMM 32-41-11 OPS TEST OK", Release "IST 2026-11-12 STAMP DMO 4239".
  Çıktı: `document_type: "ATL"`, `record_ref.value: "ATL 4416"`, `ignored_blocks: ["Madde 1: NIL"]`, `items`: yalnızca `item_index: 2` (`ata_chapter: "32"`, `description: "NOSE WHEEL REPLACED IAW AMM 32-41-11 OPS TEST OK"`, `station: "IST"`, `date: "2026-11-12"`, `approver_stamp: "DMO 4239"`).
- Örnek 2 (ATL-03 — 2 geçerli madde):
  Her iki madde de doluysa `items` dizisinde 2 eleman (`item_index: 1` ve `item_index: 2`) döner.
- Örnek 3 (ATL-04 — ITEM 1 "NO DEFECTS", ITEM 2 "SAME ITEM"):
  `items: []` (0 madde) ve `ignored_blocks: ["Madde 1: NO DEFECTS", "Madde 2: SAME ITEM"]` döner.
''';
  }

  String _buildContextHintsSection(ExtractionContext context) {
    final regs = context.knownRegistrations.take(15).join(', ');
    final locs = context.knownLocations.take(15).join(', ');
    final stamps = context.knownSupervisors.take(15).join(', ');
    return '''
KULLANICI GEÇMİŞİ İPUÇLARI (Yalnızca belirsiz harf/rakam okumalarında referans al, belgede yoksa uydurma):
- Bilinen Tesciller: ${regs.isEmpty ? 'TC-DMA, TC-DMB, TC-DMC' : regs}
- Sık Kullanılan İstasyonlar: ${locs.isEmpty ? 'IST, SAW, AYT, ESB, ADB' : locs}
- Bilinen Mühür Kodları: ${stamps.isEmpty ? 'DMO 4239' : stamps}
''';
  }

  /// Faz 5: Görsel hazırlığı (EXIF yön düzeltme, isteğe bağlı kırpma çerçevesi,
  /// uzun kenarı ~1600 piksele küçültme ve JPEG kodlama) arka plan izolatında çalışır.
  static Future<Uint8List?> prepareImageForAiScan({
    required String imagePath,
    ui.Rect? normalizedCropRect,
    ui.Rect? cropRectFraction,
  }) async {
    final file = File(imagePath);
    if (!file.existsSync()) return null;
    final rawBytes = await file.readAsBytes();
    final crop = normalizedCropRect ?? cropRectFraction;
    final cropLeft = crop?.left;
    final cropTop = crop?.top;
    final cropWidth = crop?.width;
    final cropHeight = crop?.height;
    final cropRight = crop?.right;
    final cropBottom = crop?.bottom;

    return Isolate.run(() {
      final decoded = img.decodeImage(rawBytes);
      if (decoded == null) {
        return rawBytes;
      }

      var oriented = img.bakeOrientation(decoded);

      // Kullanıcı belirli bir maddeyi çerçevelediyse kırp
      if (cropLeft != null &&
          cropTop != null &&
          cropWidth != null &&
          cropHeight != null &&
          cropRight != null &&
          cropBottom != null &&
          cropWidth > 0.05 &&
          cropHeight > 0.05 &&
          (cropLeft > 0.01 ||
              cropTop > 0.01 ||
              cropRight < 0.99 ||
              cropBottom < 0.99)) {
        final x = (cropLeft.clamp(0.0, 0.95) * oriented.width).round();
        final y = (cropTop.clamp(0.0, 0.95) * oriented.height).round();
        final w = (cropWidth.clamp(0.05, 1.0) * oriented.width)
            .round()
            .clamp(1, oriented.width - x);
        final h = (cropHeight.clamp(0.05, 1.0) * oriented.height)
            .round()
            .clamp(1, oriented.height - y);
        oriented = img.copyCrop(oriented, x: x, y: y, width: w, height: h);
      }

      // Uzun kenarı en fazla 1600 piksele küçült ve ~%80 JPEG kalitesiyle sıkıştır (Rapor 3 Böl. 4.3)
      final maxEdge =
          oriented.width > oriented.height ? oriented.width : oriented.height;
      if (maxEdge > 1600) {
        if (oriented.width >= oriented.height) {
          oriented = img.copyResize(oriented, width: 1600);
        } else {
          oriented = img.copyResize(oriented, height: 1600);
        }
      }

      return Uint8List.fromList(img.encodeJpg(oriented, quality: 80));
    });
  }

  /// Faz 5: Tam AI tarama oturumu (yetki/kota kontrolü, görsel hazırlama, 30 sn
  /// zaman aşımı, cihaz içi ML Kit ile basılı alan karşılaştırması, onay ekranına bağlama).
  Future<AiScanSessionOutcome> scanWithAi({
    required String imagePath,
    required ExtractionContext context,
    ui.Rect? normalizedCropRect,
    ui.Rect? cropRectFraction,
    TaskCardExtractionResult? mlKitCrossCheck,
    Duration? timeout,
    bool Function()? isCancelled,
    bool isProUser = false,
  }) async {
    final sw = Stopwatch()..start();

    // 1. İzin kontrolü (Faz 7: İzin verilmeden hiçbir görsel cihazdan çıkmaz)
    final consent = await hasUserConsent();
    if (!consent) {
      return const AiScanSessionOutcome(
        errorType: AiScanErrorType.noConsent,
        errorMessageTr: 'AI taraması için veri gönderim izni verilmedi.',
        errorMessageEn: 'Consent for AI image scanning was not granted.',
      );
    }

    // 2. Yetki ve günlük kota kontrolü (Faz 3 & Faz 6)
    final entitlement = await checkEntitlement(isProUser: isProUser);
    if (!entitlement.canScanNow) {
      final savedPhoto =
          (await _photoService.compressAndSaveFile(imagePath)) ?? imagePath;
      return AiScanSessionOutcome(
        errorType: entitlement.isQuotaExhausted
            ? AiScanErrorType.quotaExhausted
            : AiScanErrorType.disabledOrUnsupported,
        errorMessageTr: entitlement.disabledReasonTr,
        errorMessageEn: entitlement.disabledReasonEn,
        savedPhotoPath: savedPhoto,
        displayImagePath: imagePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    await DocumentProfileRegistry.ensureLoaded();

    // 3. Görseli hazırla ve kayda eklenecek sıkıştırılmış kopyayı üret
    final preparedBytes = await prepareImageForAiScan(
      imagePath: imagePath,
      normalizedCropRect: normalizedCropRect ?? cropRectFraction,
    );
    if (preparedBytes == null) {
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.offlineOrNetwork,
        errorMessageTr: 'Görsel dosyası okunamadı.',
        errorMessageEn: 'Could not read image file.',
        savedPhotoPath: imagePath,
        displayImagePath: imagePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    final savedRes = await _photoService.savePrecompressedBytes(preparedBytes);
    final savedPhotoPath = savedRes.savedPath;
    final preparedFilePath = savedPhotoPath;

    if (isCancelled?.call() == true) {
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.cancelled,
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    // 4. Basılı alanları karşılaştırmak için cihaz içi ML Kit okuması (hata verirse engellemez)
    TaskCardExtractionResult? mlKitBaseline = mlKitCrossCheck;
    OcrResult? mlKitOcr;
    if (mlKitBaseline == null) {
      try {
        mlKitOcr = await _ocrService.recognizeFile(preparedFilePath);
        if (mlKitOcr.hasText) {
          mlKitBaseline = TaskCardExtractor.extractDocument(
            ocr: mlKitOcr,
            context: context,
          ).primary;
        }
      } catch (_) {}
    }

    if (isCancelled?.call() == true) {
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.cancelled,
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    // 5. Gemini modelini çağır (30 sn zaman aşımı)
    final systemPrompt = buildSystemInstruction(context);
    const userPrompt =
        'Bu havacılık bakım belgesini (ATL veya Task Card) incele ve şemaya uygun JSON döndür.';

    String rawJsonResponse;
    try {
      final caller = _customModelCaller ?? _callFirebaseGeminiModel;
      rawJsonResponse = await caller(
        jpegBytes: preparedBytes,
        modelName: _remoteConfig.aiModel,
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
      ).timeout(timeout ?? requestTimeout);
    } on TimeoutException catch (e) {
      debugPrint('[STAMP-FIREBASE] TimeoutException (30s): $e');
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.timeout,
        errorMessageTr:
            'Sunucu 30 saniye içinde yanıt vermedi, lütfen tekrar deneyin.',
        errorMessageEn:
            'Server did not respond within 30 seconds, please try again.',
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    } on SocketException catch (e) {
      debugPrint('[STAMP-FIREBASE] SocketException: $e');
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.offlineOrNetwork,
        errorMessageTr:
            'İnternet bağlantınızı kontrol edin. Hızlı tarama ile veya elle devam edebilirsiniz.',
        errorMessageEn:
            'Please check your internet connection. You can continue with Fast scan or manually.',
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    } on FirebaseAIException catch (e) {
      debugPrint('[STAMP-FIREBASE] FirebaseAIException: ${e.message}');
      final classified = _classifyAiHttpError(e.message);
      return AiScanSessionOutcome(
        errorType: classified.errorType,
        errorMessageTr: classified.messageTr,
        errorMessageEn: classified.messageEn,
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      debugPrint('[STAMP-FIREBASE] AI tarama hatası: $e');
      final msg = e.toString();
      final isNoFirebase = !_firebaseInitialized ||
          msg.contains('No Firebase App') ||
          msg.contains('REPLACE_WITH_FLUTTERFIRE');
      if (isNoFirebase) {
        return AiScanSessionOutcome(
          errorType: AiScanErrorType.firebaseNotConfigured,
          errorMessageTr:
              'Firebase projesi henüz bağlanmamış (google-services.json eksik). Görsel kayda eklendi; Hızlı tarama ile veya elle devam edebilirsin.',
          errorMessageEn:
              'Firebase project is not configured yet (missing google-services.json). You can continue with Fast scan or manually.',
          savedPhotoPath: savedPhotoPath,
          displayImagePath: preparedFilePath,
          elapsedMs: sw.elapsedMilliseconds,
        );
      }
      final classified = _classifyAiHttpError(msg);
      return AiScanSessionOutcome(
        errorType: classified.errorType,
        errorMessageTr: classified.messageTr,
        errorMessageEn: classified.messageEn,
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    if (isCancelled?.call() == true) {
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.cancelled,
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    // 6. Şema ayrıştırma, biçim doğrulama ve ML Kit hibrit karşılaştırma
    final DocumentExtractionResult validatedDoc;
    try {
      validatedDoc = parseAndValidateAiResponse(
        rawJson: rawJsonResponse,
        context: context,
        mlKitBaseline: mlKitBaseline,
      );
    } on FormatException catch (e) {
      return AiScanSessionOutcome(
        errorType: AiScanErrorType.invalidSchema,
        errorMessageTr:
            'AI yanıtı beklenen şemaya uymadı (${e.message}). Görsel kayda eklendi; elle devam edebilirsin.',
        errorMessageEn:
            'AI response did not match the expected schema. Image is attached; you can continue manually.',
        savedPhotoPath: savedPhotoPath,
        displayImagePath: preparedFilePath,
        elapsedMs: sw.elapsedMilliseconds,
      );
    }

    // Başarılı yanıt alındıktan sonra günlük sayacı 1 artır
    await incrementDailyScanCount();

    final syntheticOcr = mlKitOcr ??
        OcrResult(
          rawText: rawJsonResponse,
          blockCount: validatedDoc.items.length,
          lineCount: validatedDoc.items.length * 4,
          effectiveImagePath: preparedFilePath,
        );

    final session = TaskCardScanSessionResult(
      originalImagePath: preparedFilePath,
      effectiveImagePath: preparedFilePath,
      savedImagePath: savedPhotoPath,
      ocr: syntheticOcr,
      documentExtraction: validatedDoc,
    );

    return AiScanSessionOutcome(
      errorType: AiScanErrorType.none,
      session: session,
      savedPhotoPath: savedPhotoPath,
      displayImagePath: preparedFilePath,
      elapsedMs: sw.elapsedMilliseconds,
    );
  }

  Future<String> _callFirebaseGeminiModel({
    required Uint8List jpegBytes,
    required String modelName,
    required String systemPrompt,
    required String userPrompt,
  }) async {
    if (!_firebaseInitialized) {
      await initializeFirebaseAndConfig();
    }
    final normalizedPrimary = (modelName.trim().isEmpty ||
            modelName.trim() == 'gemini-2.5-flash' ||
            modelName.trim() == 'gemini-2.5-flash-lite')
        ? 'gemini-3.5-flash-lite'
        : modelName.trim();

    final candidateModels = <String>[
      normalizedPrimary,
      if (normalizedPrimary != 'gemini-3.5-flash-lite') 'gemini-3.5-flash-lite',
      if (normalizedPrimary != 'gemini-3.1-flash-lite-preview')
        'gemini-3.1-flash-lite-preview',
      if (normalizedPrimary != 'gemini-3.8-flash') 'gemini-3.8-flash',
    ];

    final ai = FirebaseAI.googleAI();
    Object? lastError;

    for (final candidate in candidateModels) {
      try {
        final model = ai.generativeModel(
          model: candidate,
          systemInstruction: Content.system(systemPrompt),
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            responseSchema: buildResponseSchema(),
            temperature: 0.1,
          ),
        );

        final response = await model.generateContent([
          Content.multi([
            InlineDataPart('image/jpeg', jpegBytes),
            TextPart(userPrompt),
          ]),
        ]);

        final text = response.text;
        if (text != null && text.trim().isNotEmpty) {
          return text.trim();
        }
        lastError = const FormatException('Model boş yanıt döndürdü.');
      } catch (e) {
        debugPrint('[STAMP-FIREBASE] Model ($candidate) hatası: $e');
        lastError = e;
      }
    }

    if (lastError != null) {
      throw lastError;
    }
    throw const FormatException('Model boş yanıt döndürdü.');
  }

  /// Rapor 3 Böl. 4.3: HTTP durum kodlarını (401/403, 404, 413, 429, 500/503) ve ağ
  /// hatalarını ayrıştırarak kullanıcı dostu hata mesajı üretir.
  static ({
    AiScanErrorType errorType,
    String messageTr,
    String messageEn,
  }) _classifyAiHttpError(String rawMessage) {
    final upper = rawMessage.toUpperCase();
    if (upper.contains('SOCKETEXCEPTION') ||
        upper.contains('FAILED HOST LOOKUP') ||
        upper.contains('NETWORK IS UNREACHABLE') ||
        upper.contains('CONNECTION REFUSED') ||
        upper.contains('CLIENTEXCEPTION')) {
      return (
        errorType: AiScanErrorType.offlineOrNetwork,
        messageTr:
            'İnternet bağlantınızı kontrol edin. Hızlı tarama ile veya elle devam edebilirsiniz.',
        messageEn:
            'Please check your internet connection. You can continue with Fast scan or manually.',
      );
    }
    if (upper.contains('413') || upper.contains('PAYLOAD TOO LARGE')) {
      return (
        errorType: AiScanErrorType.modelRejected,
        messageTr:
            'Görsel boyutu çok büyük (HTTP 413). Lütfen ilgili alanı kırparak tekrar deneyin.',
        messageEn:
            'Image payload is too large (HTTP 413). Please crop the relevant area and try again.',
      );
    }
    if (upper.contains('429') ||
        upper.contains('RESOURCE_EXHAUSTED') ||
        upper.contains('QUOTA')) {
      return (
        errorType: AiScanErrorType.quotaExhausted,
        messageTr:
            'AI servisi yoğunluk/kota sınırına ulaştı (HTTP 429). Lütfen birkaç saniye sonra tekrar deneyin.',
        messageEn:
            'AI service rate limit reached (HTTP 429). Please try again in a few seconds.',
      );
    }
    if (upper.contains('401') ||
        upper.contains('403') ||
        upper.contains('PERMISSION_DENIED') ||
        upper.contains('UNAUTHENTICATED') ||
        upper.contains('API_KEY')) {
      return (
        errorType: AiScanErrorType.modelRejected,
        messageTr:
            'AI servisi yetki doğrulaması başarısız oldu (HTTP 401/403). Lütfen tekrar deneyin veya Hızlı tarama kullanın.',
        messageEn:
            'AI service authorization failed (HTTP 401/403). Please try again or use Fast scan.',
      );
    }
    if (upper.contains('500') ||
        upper.contains('503') ||
        upper.contains('UNAVAILABLE') ||
        upper.contains('INTERNAL') ||
        upper.contains('HIGH DEMAND') ||
        upper.contains('DEADLINE EXPIRED')) {
      return (
        errorType: AiScanErrorType.timeout,
        messageTr:
            'Sunucu yanıt vermedi veya şu anda yoğun (HTTP 500/503), lütfen tekrar deneyin.',
        messageEn:
            'Server did not respond or is busy (HTTP 500/503), please try again.',
      );
    }
    final shortDetail = rawMessage.length > 120
        ? '${rawMessage.substring(0, 120)}...'
        : rawMessage;
    return (
      errorType: AiScanErrorType.modelRejected,
      messageTr:
          'AI servisi yanıtı işlenemedi ($shortDetail). Tekrar deneyebilir veya Hızlı tarama ile devam edebilirsiniz.',
      messageEn:
          'Could not process AI service response ($shortDetail). You can retry or continue with Fast scan.',
    );
  }

  /// Faz 4 & Faz 5: Modelin JSON çıktısını ayrıştırır, NIL ve SAME ITEM maddelerini
  /// eler, cihaz içi doğrulama kurallarından geçirir ve basılı alanları ML Kit ile karşılaştırır.
  static DocumentExtractionResult parseAndValidateAiResponse({
    String? rawJson,
    String? rawJsonText,
    ExtractionContext context = const ExtractionContext(),
    TaskCardExtractionResult? mlKitBaseline,
    TaskCardExtractionResult? mlKitCrossCheck,
  }) {
    final sourceJson = rawJson ?? rawJsonText ?? '';
    final baseline = mlKitBaseline ?? mlKitCrossCheck;
    final cleaned = sourceJson
        .trim()
        .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();

    final Object? decoded;
    try {
      decoded = jsonDecode(cleaned);
    } catch (e) {
      throw FormatException('Geçersiz JSON: $e');
    }
    if (decoded is! Map) {
      throw const FormatException('JSON kök nesnesi Map değil.');
    }
    final root = Map<String, dynamic>.from(decoded);
    final config = DocumentProfileRegistry.current;

    final docTypeStr = ((root['document_type'] ?? root['documentType'])
                as String? ??
            'GENERIC')
        .trim()
        .toUpperCase();
    final docType = switch (docTypeStr) {
      'ATL' => ScanDocumentType.atl,
      'TASK_CARD' || 'NRC' => ScanDocumentType.taskCard,
      _ => ScanDocumentType.generic,
    };

    ({String? value, String confidence}) readField(
      Map<String, dynamic> parent,
      String key, {
      String? altKey,
      String defaultConfidence = 'high',
    }) {
      final raw = parent.containsKey(key)
          ? parent[key]
          : (altKey != null ? parent[altKey] : null);
      if (raw is Map) {
        final m = Map<String, dynamic>.from(raw);
        final val = m['value']?.toString().trim();
        final conf =
            (m['confidence'] as String? ?? defaultConfidence).trim().toLowerCase();
        return (
          value: (val == null || val.isEmpty || val == 'null') ? null : val,
          confidence: conf,
        );
      }
      if (raw != null && raw.toString().trim().isNotEmpty && raw.toString() != 'null') {
        final parentConf =
            (parent['confidence'] as String? ?? defaultConfidence).trim().toLowerCase();
        return (value: raw.toString().trim(), confidence: parentConf);
      }
      return (value: null, confidence: 'low');
    }

    double confScore(String level) {
      return switch (level.trim().toLowerCase()) {
        'high' => 0.94,
        'medium' => 0.86,
        _ => 0.50,
      };
    }

    bool isCriticalLowConf(String level) =>
        level.trim().toLowerCase() == 'low';

    // 1. Belge üst alanları: record_ref, registration, ac_type
    final rawRef = readField(root, 'record_ref', altKey: 'recordRef');
    final rawReg = readField(root, 'registration');
    final rawAcType = readField(root, 'ac_type', altKey: 'acType');

    ScannedFieldResult<String> buildHeaderStringField({
      required ({String? value, String confidence}) aiField,
      required ScannedFieldResult<String>? mlKitField,
      required String fieldLabel,
      String Function(String)? normalizeFn,
      bool Function(String)? formatValidator,
      ScannedFieldResult<String> Function(ScannedFieldResult<String>)?
          historyCheckFn,
    }) {
      var val = aiField.value;
      if (val == null || val.isEmpty || config.isKnownLabelText(val)) {
        return const ScannedFieldResult<String>.empty();
      }
      if (normalizeFn != null) {
        val = normalizeFn(val);
      }
      if (val.isEmpty) {
        return const ScannedFieldResult<String>.empty();
      }

      final isLowConf = isCriticalLowConf(aiField.confidence);
      final isFormatValid =
          formatValidator == null || formatValidator(val);
      var forceReview = isLowConf || !isFormatValid;
      String? note = isLowConf
          ? '$fieldLabel düşük güvenle okundu — kontrol önerilir'
          : (!isFormatValid
              ? '$fieldLabel beklenen formatla uyuşmuyor — kontrol önerilir'
              : null);

      // Yalnızca yüksek güvenli ML Kit basılı okumasıyla belirgin fark varsa uyar
      if (mlKitField != null &&
          mlKitField.isHighConfidence &&
          mlKitField.value != null &&
          mlKitField.value!.trim().isNotEmpty &&
          mlKitField.value!.trim().toUpperCase() != val.trim().toUpperCase()) {
        forceReview = true;
        note =
            '$fieldLabel alanı cihaz okumasıyla (${mlKitField.value}) uyuşmuyor — kontrol önerilir';
      }

      var result = ScannedFieldResult<String>(
        value: val,
        confidence: forceReview ? 0.55 : confScore(aiField.confidence),
        sourceText: aiField.value,
        repairNote: note,
        forceReview: forceReview,
      );

      if (historyCheckFn != null && isLowConf) {
        result = historyCheckFn(result);
      }
      return result;
    }

    final headerRef = buildHeaderStringField(
      aiField: rawRef,
      mlKitField: baseline?.recordRef,
      fieldLabel: 'Referans',
      normalizeFn: (v) {
        if (docType == ScanDocumentType.atl) {
          final m = RegExp(r'^(?:ATL|TLB|PAGE|NO|№)?\s*0*(\d{3,7})$',
                  caseSensitive: false)
              .firstMatch(v.trim());
          if (m != null) return 'ATL ${m.group(1)}';
        }
        return v.trim();
      },
    );

    final headerReg = buildHeaderStringField(
      aiField: rawReg,
      mlKitField: baseline?.registration,
      fieldLabel: 'Tescil',
      normalizeFn: (v) => v.trim().toUpperCase(),
      formatValidator: (v) => RegExp(
        r'^[A-Z0-9]{1,2}-[A-Z0-9]{2,5}$|^[A-Z]{1,2}\d{3,5}[A-Z]{0,2}$',
      ).hasMatch(v),
      historyCheckFn: (f) => OcrRepairHelper.checkRegistrationHistory(
        f,
        context.knownRegistrations,
      ),
    );

    final headerAcType = buildHeaderStringField(
      aiField: rawAcType,
      mlKitField: baseline?.acType,
      fieldLabel: 'Uçak tipi',
      normalizeFn: (v) => v.trim().toUpperCase(),
      formatValidator: (v) =>
          v.length >= 2 &&
          v.length <= 20 &&
          RegExp(r'^[A-Za-z0-9][A-Za-z0-9\-\s/\.]{0,18}[A-Za-z0-9]$')
              .hasMatch(v),
      historyCheckFn: (f) =>
          OcrRepairHelper.checkAcTypeHistory(f, context.knownAcTypes),
    );

    final ignoredReasons = <String>[
      for (final r in ((root['ignored_blocks'] ?? root['ignoredBlocks'])
              as List? ??
          const []))
        if (r.toString().trim().isNotEmpty) r.toString().trim(),
    ];

    final rawItems = root['items'];
    if (rawItems is! List) {
      throw const FormatException('"items" alanı bir liste olmalıdır.');
    }

    final validItems = <TaskCardExtractionResult>[];

    for (var i = 0; i < rawItems.length; i++) {
      final entry = rawItems[i];
      if (entry is! Map) continue;
      final itemMap = Map<String, dynamic>.from(entry);
      final itemIdx =
          ((itemMap['item_index'] ?? itemMap['itemNumber']) as num?)?.toInt() ??
              (i + 1);
      final isNil =
          itemMap['is_nil_or_empty'] == true || itemMap['isNilOrEmpty'] == true;
      final isSameItem =
          itemMap['is_same_item_ref'] == true || itemMap['isSameItem'] == true;

      final descField = readField(itemMap, 'description');
      final descUpper =
          DocumentProfilesConfig.normalizeLabelToken(descField.value ?? '');

      if (isNil || config.emptyBlockMarkers.contains(descUpper)) {
        ignoredReasons.add('Madde $itemIdx: boş / NIL blok');
        continue;
      }
      if (isSameItem || config.sameItemMarkers.any(descUpper.contains)) {
        ignoredReasons.add('Madde $itemIdx: SAME ITEM atıfı');
        continue;
      }

      // ATA doğrulama (katalog kontrolüyle — Rapor 4 Böl. 5: sadece low conf durumunda uyarı)
      final ataField = readField(itemMap, 'ata_chapter', altKey: 'ata');
      ScannedFieldResult<String> ataResult =
          const ScannedFieldResult<String>.empty();
      if (ataField.value != null) {
        final m = RegExp(r'(\d{2})').firstMatch(
          OcrRepairHelper.repairDigits(ataField.value!),
        );
        if (m != null) {
          final code = m.group(1)!;
          final validSet = context.validAtaChapters.isEmpty
              ? TaskCardExtractor.validAtaChapters
              : context.validAtaChapters;
          if (validSet.contains(code)) {
            final needsCheck = isCriticalLowConf(ataField.confidence);
            ataResult = ScannedFieldResult<String>(
              value: code,
              confidence: needsCheck ? 0.55 : confScore(ataField.confidence),
              sourceText: ataField.value,
              repairNote:
                  needsCheck ? 'ATA düşük güvenle okundu — kontrol önerilir' : null,
              forceReview: needsCheck,
              isHandwrittenSuspect: false,
            );
          }
        }
      }

      // Açıklama (Rapor 4 Böl. 5: normal taramalarda doğrudan doldur; yalnız düşük güven / metin onarımı uyarır)
      ScannedFieldResult<String> descResult =
          const ScannedFieldResult<String>.empty();
      if (descField.value != null &&
          descField.value!.trim().length >= 4 &&
          !config.isKnownLabelText(descField.value!)) {
        final rawTrimmed = descField.value!.trim();
        final repairedDesc = OcrRepairHelper.repairClockTimes(rawTrimmed);
        final isLow = isCriticalLowConf(descField.confidence);
        final needsCheck = isLow || repairedDesc != rawTrimmed;
        descResult = ScannedFieldResult<String>(
          value: repairedDesc,
          confidence: needsCheck ? 0.55 : confScore(descField.confidence),
          sourceText: descField.value,
          repairNote: needsCheck
              ? 'Düşük güven skoru veya metin onarımı — kontrol önerilir'
              : null,
          forceReview: needsCheck,
          isHandwrittenSuspect: false,
        );
      }

      if (ataResult.value == null && descResult.value == null) {
        ignoredReasons.add('Madde $itemIdx: anlamlı bakım verisi yok');
        continue;
      }

      // Tarih
      final dateField = readField(itemMap, 'date');
      ScannedFieldResult<DateTime> dateResult =
          const ScannedFieldResult<DateTime>.empty();
      if (dateField.value != null) {
        final parsed = DateTime.tryParse(dateField.value!.trim()) ??
            ExcelImportService.parseExcelDate(dateField.value!);
        if (parsed != null && parsed.year >= 2000 && parsed.year <= 2100) {
          final needsCheck = isCriticalLowConf(dateField.confidence);
          dateResult = ScannedFieldResult<DateTime>(
            value: DateTime(parsed.year, parsed.month, parsed.day),
            confidence: needsCheck ? 0.55 : confScore(dateField.confidence),
            sourceText: dateField.value,
            repairNote: needsCheck
                ? 'Tarih düşük güvenle okundu — kontrol önerilir'
                : null,
            forceReview: needsCheck,
            isHandwrittenSuspect: false,
          );
        }
      }

      // İstasyon (3-4 harf IATA/ICAO doğrulaması)
      final stnField = readField(itemMap, 'station');
      ScannedFieldResult<String> locResult =
          const ScannedFieldResult<String>.empty();
      if (stnField.value != null) {
        final rawStn = stnField.value!.trim().toUpperCase();
        final isLowStn = isCriticalLowConf(stnField.confidence);
        final locCheck = OcrRepairHelper.validateOrRepairLocation(
          rawToken: rawStn,
          config: config,
          knownLocations: context.knownLocations,
          hasStationLabel: true,
        );
        if (locCheck != null) {
          final needsCheck = isLowStn || locCheck.wasRepaired;
          locResult = locCheck.copyWith(
            confidence: needsCheck ? 0.55 : confScore(stnField.confidence),
            forceReview: needsCheck,
            isHandwrittenSuspect: false,
            repairNote: locCheck.repairNote ??
                (needsCheck
                    ? 'İstasyon düşük güvenle okundu — kontrol önerilir'
                    : null),
          );
        } else if (RegExp(r'^[A-Z]{3,4}$').hasMatch(rawStn) &&
            !config.isKnownLabelText(rawStn) &&
            !config.nonStationWords.contains(rawStn)) {
          locResult = ScannedFieldResult<String>(
            value: rawStn,
            confidence: isLowStn ? 0.55 : confScore(stnField.confidence),
            sourceText: stnField.value,
            repairNote: isLowStn
                ? 'İstasyon düşük güvenle okundu — kontrol önerilir'
                : null,
            forceReview: isLowStn,
            isHandwrittenSuspect: false,
          );
        }
      }

      // Mühür (kişi adlarını reddet, mühür biçimini doğrula)
      final stampField =
          readField(itemMap, 'approver_stamp', altKey: 'approverStamp');
      ScannedFieldResult<String> stampResult =
          const ScannedFieldResult<String>.empty();
      if (stampField.value != null) {
        final cleanStamp = stampField.value!.trim().toUpperCase();
        // Mühürde en az iki rakam olmalı (kişi adı olmasın)
        if (RegExp(r'\d{2,}').hasMatch(cleanStamp) &&
            !config.isKnownLabelText(cleanStamp)) {
          final needsCheck = isCriticalLowConf(stampField.confidence);
          stampResult = ScannedFieldResult<String>(
            value: cleanStamp,
            confidence: needsCheck ? 0.55 : confScore(stampField.confidence),
            sourceText: stampField.value,
            repairNote:
                needsCheck ? 'Mühür düşük güvenle okundu — kontrol önerilir' : null,
            forceReview: needsCheck,
            isHandwrittenSuspect: false,
          );
        }
      }

      // Süre
      ScannedFieldResult<double> durResult =
          const ScannedFieldResult<double>.empty();
      final durRaw = itemMap['duration_hours'] ?? itemMap['durationHours'];
      if (durRaw is Map && durRaw['value'] != null) {
        final v = (durRaw['value'] as num?)?.toDouble() ??
            double.tryParse(durRaw['value'].toString());
        if (v != null && v > 0 && v <= 200) {
          final conf =
              (durRaw['confidence'] as String? ?? 'high').toLowerCase();
          final needsCheck = isCriticalLowConf(conf);
          durResult = ScannedFieldResult<double>(
            value: v,
            confidence: needsCheck ? 0.55 : confScore(conf),
            sourceText: v.toString(),
            repairNote:
                needsCheck ? 'Süre düşük güvenle okundu — kontrol önerilir' : null,
            forceReview: needsCheck,
          );
        }
      } else if (durRaw is num) {
        final v = durRaw.toDouble();
        if (v > 0 && v <= 200) {
          final parentConf =
              (itemMap['confidence'] as String? ?? 'high').trim().toLowerCase();
          final needsCheck = isCriticalLowConf(parentConf);
          durResult = ScannedFieldResult<double>(
            value: v,
            confidence: needsCheck ? 0.55 : confScore(parentConf),
            sourceText: v.toString(),
            repairNote:
                needsCheck ? 'Süre düşük güvenle okundu — kontrol önerilir' : null,
            forceReview: needsCheck,
          );
        }
      }

      // Madde bazlı referans varsa ve üst referans boşsa kullan
      var itemRef = headerRef;
      if (itemRef.value == null) {
        final itemRefField =
            readField(itemMap, 'record_ref', altKey: 'recordRef');
        if (itemRefField.value != null) {
          itemRef = buildHeaderStringField(
            aiField: itemRefField,
            mlKitField: baseline?.recordRef,
            fieldLabel: 'Referans',
          );
        }
      }

      validItems.add(
        TaskCardExtractionResult(
          registration: headerReg,
          date: dateResult,
          acType: headerAcType,
          ataChapter: ataResult,
          recordRef: itemRef,
          description: descResult,
          location: locResult,
          durationHours: durResult,
          approverStamp: stampResult,
          detectedProfile: 'AI_$docTypeStr',
          documentType: docType,
          itemIndex: itemIdx,
        ),
      );
    }

    return DocumentExtractionResult(
      documentType: docType,
      detectedProfile: 'AI_$docTypeStr',
      items: validItems,
      ignoredBlockReasons: ignoredReasons,
    );
  }

  /// Faz 5: Hızlı tarama (ML Kit) sonrasında "AI ile tekrar dene" önerilmeli mi?
  /// Belge ATL ise ya da çok az alan (<= 2) doldurulabildiyse önerilir.
  static bool shouldSuggestAiRetry(TaskCardScanSessionResult fastSession) {
    if (fastSession.documentType == ScanDocumentType.atl) {
      return true;
    }
    if (fastSession.hasError || fastSession.isVeryLowText) {
      return true;
    }
    final ex = fastSession.extraction;
    var filled = 0;
    if (ex.ataChapter.hasValue) filled++;
    if (ex.description.hasValue) filled++;
    if (ex.registration.hasValue) filled++;
    if (ex.acType.hasValue) filled++;
    if (ex.location.hasValue) filled++;
    if (ex.recordRef.hasValue) filled++;
    return filled <= 2;
  }

  static int compareSemver(String a, String b) {
    List<int> parts(String s) {
      final clean = s.split('+').first.split('-').first.trim();
      return clean
          .split('.')
          .map((p) => int.tryParse(p) ?? 0)
          .toList();
    }

    final pa = parts(a);
    final pb = parts(b);
    for (var i = 0; i < 3; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }
}
