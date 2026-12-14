import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/services/document_profile_registry.dart';
import '../../../data/services/firebase_ai_scan_service.dart';
import '../../../data/services/ocr_service.dart';
import '../../../data/services/task_card_extractor.dart';
import '../../../data/services/task_card_scanner_service.dart';
import '../../../domain/models/experience_models.dart';
import '../../core/app_theme.dart';
import '../../core/common_widgets.dart';
import '../../view_models/app_view_model.dart';
import 'ai_scan_dialogs.dart';
import 'atl_item_picker_sheet.dart';
import 'experience_item_form_screen.dart';
import 'ocr_debug_screen.dart';

class ExperienceAddTab extends StatefulWidget {
  final AppViewModel viewModel;

  const ExperienceAddTab({super.key, required this.viewModel});

  @override
  State<ExperienceAddTab> createState() => _ExperienceAddTabState();
}

class _ExperienceAddTabState extends State<ExperienceAddTab> {
  Future<ExperienceFormPostAction?> _openManualForm({
    TaskCardExtractionResult? scanExtraction,
    DocumentExtractionResult? scanDocumentExtraction,
    String? scannedPhotoPath,
    String? scannedOriginalPath,
    OcrResult? scanOcrResult,
    bool suppressPostSaveSheet = false,
  }) async {
    final result = await Navigator.of(context).push<ExperienceFormPostAction>(
      MaterialPageRoute(
        builder: (_) => ExperienceItemFormScreen(
          viewModel: widget.viewModel,
          scanExtraction: scanExtraction,
          scanDocumentExtraction: scanDocumentExtraction,
          scannedPhotoPath: scannedPhotoPath,
          scannedOriginalPath: scannedOriginalPath,
          scanOcrResult: scanOcrResult,
          suppressPostSaveSheet: suppressPostSaveSheet,
        ),
      ),
    );
    if (!mounted) return result;
    if (result == ExperienceFormPostAction.scanAnother) {
      await _startScanFlow();
    } else if (result == ExperienceFormPostAction.continueWithSameDetails) {
      await _openManualForm();
    }
    return result;
  }

  Future<void> _startScanFlow() async {
    final vm = widget.viewModel;
    final s = vm.strings;
    final entitlement = await vm.getAiScanEntitlement();
    if (!mounted) return;

    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      color: AppTheme.primaryBlue,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.fastScanTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '· ${s.fastScanSubtitle}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              ListTile(
                key: const Key('scan_from_camera_tile'),
                leading: const Icon(Icons.camera_alt_rounded),
                title: const Text('Kameradan Belge Tara'),
                subtitle: const Text(
                  'Kenar bulma ve düzleştirme özellikli belge tarayıcı',
                ),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              ListTile(
                key: const Key('scan_from_gallery_tile'),
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Galeriden Görsel Seç'),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              ListTile(
                key: const Key('scan_from_text_tile'),
                leading: const Icon(Icons.text_snippet_outlined),
                title: const Text('Task Card Metninden Otomatik Doldur'),
                subtitle: const Text(
                  'OCR veya kopyalanmış task card metnini ayrıştır',
                ),
                onTap: () => Navigator.of(ctx).pop('text'),
              ),
              if (entitlement.isFeatureVisible) ...[
                const Divider(height: 16),
                ListTile(
                  key: const Key('scan_mode_ai_tile'),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.followUpAmber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppTheme.followUpAmber,
                    ),
                  ),
                  title: Row(
                    children: [
                      Text(
                        s.aiScanTitle,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: entitlement.canScanNow
                              ? AppTheme.activeGreen.withValues(alpha: 0.15)
                              : AppTheme.errorRed.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s.aiQuotaRemaining(
                            entitlement.remainingToday,
                            entitlement.dailyLimit,
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: entitlement.canScanNow
                                ? AppTheme.activeGreen
                                : AppTheme.errorRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${s.aiScanSubtitle} ${s.aiScanPrivacyNotice}',
                  ),
                  onTap: () => Navigator.of(ctx).pop('ai'),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (choice == null || !mounted) return;
    final extContext = vm.buildExtractionContext();

    if (choice == 'ai') {
      await _startAiScanFlow();
      return;
    }

    if (choice == 'text') {
      final rawText = await _promptTaskCardTextDialog();
      if (rawText == null || rawText.trim().isEmpty || !mounted) return;
      final session = vm.scannerService.scanFromText(
        rawText,
        context: extContext,
      );
      await _handleDocumentSession(session);
      return;
    }

    final imagePath = await vm.scannerService.pickImagePath(
      fromCamera: choice == 'camera',
    );
    if (imagePath == null || !mounted) return;

    await _runFastScanOnImage(imagePath, extContext);
  }

  Future<void> _runFastScanOnImage(
    String imagePath,
    ExtractionContext extContext,
  ) async {
    final vm = widget.viewModel;
    // OCR işlemi sürerken kullanıcıya ilerleme göstergesi sun.
    var loadingVisible = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text('Belge analiz ediliyor (ML Kit OCR)...')),
            ],
          ),
        ),
      ),
    ).then((_) => loadingVisible = false);

    late final TaskCardScanSessionResult session;
    try {
      session = await vm.scannerService.scanImageFile(
        imagePath,
        context: extContext,
      );
    } finally {
      if (loadingVisible && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
    if (!mounted) return;

    await _handleDocumentSession(session, sourceImagePath: imagePath);
  }

  Future<void> _startAiScanFlow({
    String? preselectedImagePath,
    TaskCardExtractionResult? mlKitCrossCheck,
  }) async {
    final vm = widget.viewModel;
    final s = vm.strings;

    final entitlement = await vm.getAiScanEntitlement();
    if (!mounted) return;
    if (!entitlement.canScanNow) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entitlement.blockReasonMessage ?? s.aiDailyLimitReached,
          ),
        ),
      );
      return;
    }

    final hasConsent = await vm.hasAiScanConsent();
    if (!mounted) return;
    if (!hasConsent) {
      final accepted = await AiScanConsentDialog.show(context, s);
      if (!accepted || !mounted) return;
      await vm.setAiScanConsent(true);
      if (!mounted) return;
    }

    String? imagePath = preselectedImagePath;
    if (imagePath == null) {
      final sourceChoice = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('ai_scan_camera_tile'),
                leading: const Icon(Icons.camera_alt_rounded),
                title: Text(s.cameraOption),
                onTap: () => Navigator.of(ctx).pop('camera'),
              ),
              ListTile(
                key: const Key('ai_scan_gallery_tile'),
                leading: const Icon(Icons.photo_library_rounded),
                title: Text(s.galleryOption),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
            ],
          ),
        ),
      );
      if (sourceChoice == null || !mounted) return;
      imagePath = await vm.scannerService.pickImagePath(
        fromCamera: sourceChoice == 'camera',
      );
    }
    if (imagePath == null || !mounted) return;

    final cropFraction = await AiImageCropDialog.show(
      context,
      imagePath: imagePath,
      strings: s,
    );
    if (cropFraction == null || !mounted) return;

    final extContext = vm.buildExtractionContext();

    // Eğer ML Kit çapraz doğrulama sonucu henüz yoksa ve tam sayfa taranıyorsa hızlıca almayı dene
    TaskCardExtractionResult? crossCheck = mlKitCrossCheck;
    if (crossCheck == null &&
        cropFraction.width >= 0.95 &&
        cropFraction.height >= 0.95) {
      try {
        final fastSession = await vm.scannerService.scanImageFile(
          imagePath,
          context: extContext,
        );
        if (!fastSession.hasError) {
          crossCheck = fastSession.extraction;
        }
      } catch (_) {}
    }
    if (!mounted) return;

    var cancelledByUser = false;
    var dialogOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Expanded(child: Text(s.aiScanningProgress)),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('ai_scan_cancel_btn'),
              onPressed: () {
                cancelledByUser = true;
                Navigator.of(ctx).pop();
              },
              child: Text(s.cancelBtn),
            ),
          ],
        ),
      ),
    ).then((_) => dialogOpen = false);

    final aiOutcome = await vm.aiScanService.scanWithAi(
      imagePath: imagePath,
      context: extContext,
      mlKitCrossCheck: crossCheck,
      cropRectFraction: cropFraction,
      timeout: const Duration(seconds: 30),
    );

    if (dialogOpen && mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (cancelledByUser || !mounted) return;

    if (!aiOutcome.isSuccess || aiOutcome.documentExtraction == null) {
      final errAction = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.aiScanTitle),
          content: Text(
            aiOutcome.errorMessage(isTr: s.isTr) ?? s.aiErrorUnavailable,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: Text(s.cancelBtn),
            ),
            OutlinedButton(
              key: const Key('ai_fallback_fast_scan_btn'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.of(ctx).pop('fast'),
              child: Text(s.fastScanTitle),
            ),
            ElevatedButton.icon(
              key: const Key('ai_retry_scan_btn'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
              onPressed: () => Navigator.of(ctx).pop('retry'),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(s.isTr ? 'Tekrar Dene' : 'Retry'),
            ),
          ],
        ),
      );
      if (errAction == 'retry' && mounted) {
        await _startAiScanFlow(
          preselectedImagePath: imagePath,
          mlKitCrossCheck: mlKitCrossCheck,
        );
      } else if (errAction == 'fast' && mounted) {
        await _runFastScanOnImage(imagePath, extContext);
      }
      return;
    }

    String? savedPhotoPath;
    try {
      savedPhotoPath = await vm.photoService.compressAndSavePhoto(imagePath);
    } catch (_) {
      savedPhotoPath = imagePath;
    }

    final docExt = aiOutcome.documentExtraction!;
    final syntheticSession = TaskCardScanSessionResult(
      originalImagePath: imagePath,
      effectiveImagePath: imagePath,
      savedImagePath: savedPhotoPath,
      documentExtraction: docExt,
    );
    if (!mounted) return;
    await _handleDocumentSession(
      syntheticSession,
      sourceImagePath: imagePath,
      fromAiScan: true,
    );
  }

  Future<void> _handleDocumentSession(
    TaskCardScanSessionResult session, {
    String? sourceImagePath,
    bool fromAiScan = false,
  }) async {
    final vm = widget.viewModel;
    final s = vm.strings;
    final imagePath = sourceImagePath ?? session.displayImagePath ?? '';
    final ocr = session.ocr;

    if (session.hasError && ocr != null) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Tarama reddedildi (${ocr.errorCode})'),
          content: Text(
            ocr.errorMessage ?? 'Görsel okunurken beklenmeyen bir hata oluştu.',
          ),
          actions: [
            if (kDebugMode)
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('debug'),
                child: const Text('Teşhis Detayı'),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('retry'),
              child: const Text('Tekrar Tara'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('manual'),
              child: const Text('Elle Devam Et'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (kDebugMode && action == 'debug') {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OcrDebugScreen(
              imagePath: imagePath,
              ocr: ocr,
              extraction: session.extraction,
              documentExtraction: session.documentExtraction,
            ),
          ),
        );
        return;
      }
      if (action == 'retry') {
        await _startScanFlow();
        return;
      }
      if (action != 'manual') return;
    } else if (ocr != null && (!ocr.hasText || session.isVeryLowText)) {
      // Faz 4: Okunan satır sayısı çok düşükse boş bir form gösterme, uyar.
      final entitlement = await vm.getAiScanEntitlement();
      if (!mounted) return;
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Yetersiz Metin Algılandı'),
          content: Text(
            !ocr.hasText
                ? 'Görselde okunabilir metin algılanamadı. Daha yakından, aydınlık ve düz çekmeyi deneyin.'
                : 'Görselde çok az satır okundu (${ocr.lineCount} satır). Boş form açmak yerine fotoğrafı yenileyebilirsiniz.',
          ),
          actions: [
            if (kDebugMode)
              TextButton(
                onPressed: () => Navigator.of(ctx).pop('debug'),
                child: const Text('Teşhis Detayı'),
              ),
            if (entitlement.isFeatureVisible && imagePath.isNotEmpty)
              TextButton.icon(
                key: const Key('ai_retry_suggestion_btn'),
                onPressed: () => Navigator.of(ctx).pop('ai_retry'),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(s.aiRetrySuggestion),
              ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('retry'),
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (kDebugMode && action == 'debug') {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OcrDebugScreen(
              imagePath: imagePath,
              ocr: ocr,
              extraction: session.extraction,
              documentExtraction: session.documentExtraction,
            ),
          ),
        );
      } else if (action == 'ai_retry') {
        await _startAiScanFlow(
          preselectedImagePath: imagePath,
          mlKitCrossCheck: session.extraction,
        );
      } else if (action == 'retry') {
        await _startScanFlow();
      }
      return;
    } else if (session.documentType == ScanDocumentType.atl &&
        session.items.isEmpty) {
      final entitlement = await vm.getAiScanEntitlement();
      if (!mounted) return;
      // ATL sayfasında geçerli madde yok (ör. ATL-04: boş veya SAME ITEM)
      final atlAction = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('ATL Maddesi Bulunamadı'),
          content: Text(
            session.documentExtraction.ignoredBlockReasons.isEmpty
                ? 'Bu ATL sayfasında eklenecek geçerli bir bakım maddesi bulunamadı.'
                : 'Tüm bloklar atlandı:\n• ${session.documentExtraction.ignoredBlockReasons.join('\n• ')}',
          ),
          actions: [
            if (kDebugMode && ocr != null)
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OcrDebugScreen(
                        imagePath: imagePath,
                        ocr: ocr,
                        extraction: session.extraction,
                        documentExtraction: session.documentExtraction,
                      ),
                    ),
                  );
                },
                child: const Text('OCR Detayı'),
              ),
            if (!fromAiScan &&
                entitlement.isFeatureVisible &&
                imagePath.isNotEmpty)
              TextButton.icon(
                key: const Key('ai_retry_suggestion_btn'),
                onPressed: () => Navigator.of(ctx).pop('ai_retry'),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(s.aiRetrySuggestion),
              ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('ok'),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
      if (atlAction == 'ai_retry' && mounted) {
        await _startAiScanFlow(
          preselectedImagePath: imagePath,
          mlKitCrossCheck: session.extraction,
        );
      }
      return;
    }

    // Faz 5: Hızlı tarama ATL tespit ettiyse veya <= 2 alan doldurabildiyse
    // akıllı "AI ile tekrar dene" önerisini SnackBar aksiyonu olarak göster.
    if (!fromAiScan &&
        imagePath.isNotEmpty &&
        FirebaseAiScanService.shouldSuggestAiRetry(session)) {
      final entitlement = await vm.getAiScanEntitlement();
      if (!mounted) return;
      if (entitlement.isFeatureVisible) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Text(s.aiRetrySuggestionHint),
            action: SnackBarAction(
              label: s.aiRetrySuggestion,
              onPressed: () {
                _startAiScanFlow(
                  preselectedImagePath: imagePath,
                  mlKitCrossCheck: session.extraction,
                );
              },
            ),
          ),
        );
      }
    }

    if (ocr != null && ocr.qualityWarning != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(ocr.qualityWarning!),
        ),
      );
    }

    // Faz 2: ATL'de birden fazla geçerli madde varsa seçtir.
    List<TaskCardExtractionResult> selectedItems;
    if (session.hasMultipleItems) {
      final picked = await showModalBottomSheet<List<TaskCardExtractionResult>>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AtlItemPickerSheet(
          detectedProfile: session.documentExtraction.detectedProfile,
          items: session.items,
          ignoredReasons: session.documentExtraction.ignoredBlockReasons,
        ),
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      selectedItems = picked;
    } else {
      selectedItems = [session.extraction];
    }

    for (var i = 0; i < selectedItems.length; i++) {
      if (!mounted) break;
      await _openManualForm(
        scanExtraction: selectedItems[i],
        scanDocumentExtraction: session.documentExtraction,
        scannedPhotoPath: session.savedPhotoPath,
        scannedOriginalPath: session.displayImagePath,
        scanOcrResult: session.ocr,
        suppressPostSaveSheet: selectedItems.length > 1 && i < selectedItems.length - 1,
      );
    }
  }

  Future<String?> _promptTaskCardTextDialog() async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => DialogControllersScope(
        builder: (ctx, ctrls) => AlertDialog(
          title: const Text('Task Card Metni Tara'),
          content: TextField(
            key: const Key('scan_raw_text_input'),
            controller: ctrls[0],
            maxLines: 6,
            decoration: const InputDecoration(
              hintText:
                  'Örn:\nA/C REG: TC-JNA\nA/C TYPE: A320-232\nATA: 32-41\nDATE: 11/11/2026\nWO NO: WO-2026-991\nTASK DESCRIPTION: Main wheel replacement',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('İptal'),
            ),
            ElevatedButton(
              key: const Key('scan_parse_btn'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.of(ctx).pop(ctrls[0].text),
              child: const Text('Alanları Ayıkla'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openItemDetail(ExperienceItemModel item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExperienceItemFormScreen(
          viewModel: widget.viewModel,
          existingItem: item,
        ),
      ),
    );
  }

  Future<void> _handleDelete(ExperienceItemModel item) async {
    final vm = widget.viewModel;
    final s = vm.strings;
    final snap = await vm.deleteExperienceItem(item.id);
    if (snap != null && mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text('Silindi: ATA ${item.ataCode} · ${item.description}'),
          action: SnackBarAction(
            label: s.undo,
            onPressed: () {
              vm.undoDeleteExperienceItem(snap);
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = widget.viewModel;
    final s = vm.strings;
    final isEn = vm.effectiveLocale.languageCode == 'en';
    final items = vm.experienceItems;
    final carryOver = vm.carryOverDetails;

    // Group items by Bugün / Bu hafta / Bu ay / Daha eski
    final grouped = <String, List<ExperienceItemModel>>{};
    for (final item in items) {
      final label = DateFormatter.experienceDateGroupLabel(
        item.tarih,
        english: isEn,
      );
      grouped.putIfAbsent(label, () => []).add(item);
    }

    return Column(
      children: [
        // Carry-over banner if active
        if (carryOver != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.activeGreen.withValues(alpha: 0.14),
              border: Border(
                bottom: BorderSide(
                  color: AppTheme.activeGreen.withValues(alpha: 0.4),
                ),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.bolt_rounded,
                  color: AppTheme.activeGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aynı detaylarla devam: ${carryOver.registration} · ${carryOver.acType} (${DateFormatter.toUiDate(carryOver.tarih)})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: vm.clearCarryOverDetails,
                  child: Text(s.done),
                ),
              ],
            ),
          ),

        // Top side-by-side buttons: Manuel ekle & Tara (Section 5.5 Tab 1)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(
              bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  key: const Key('exp_manual_add_btn'),
                  onPressed: () => _openManualForm(),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(s.manualAdd),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('exp_scan_add_btn'),
                  onPressed: _startScanFlow,
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(s.scanCard),
                ),
              ),
            ],
          ),
        ),

        // Chronologically grouped items list
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.work_history_outlined,
                          size: 52,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isEn
                              ? 'No experience items yet'
                              : 'Henüz Experience item eklenmedi',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isEn
                              ? 'Use "Add manually" or "Scan" above to add your first maintenance item.'
                              : 'Yukarıdaki "Manuel ekle" veya "Tara" butonuyla ilk bakım işini ekleyebilirsin.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                )
              : Builder(
                  builder: (context) {
                    final rows = <({String? header, ExperienceItemModel? item})>[];
                    for (final entry in grouped.entries) {
                      rows.add((
                        header: '${entry.key} (${entry.value.length})',
                        item: null,
                      ));
                      for (final item in entry.value) {
                        rows.add((header: null, item: item));
                      }
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: rows.length,
                      itemBuilder: (context, idx) {
                        final row = rows[idx];
                        if (row.header != null) {
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: 8,
                              top: idx == 0 ? 4 : 12,
                            ),
                            child: Text(
                              row.header!,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildExperienceItemTile(theme, row.item!, s),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildExperienceItemTile(
    ThemeData theme,
    ExperienceItemModel item,
     dynamic s,
  ) {
    return Dismissible(
      key: Key('exp_dismiss_${item.id}'),
      direction: item.isFromLogbook
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppTheme.errorRed,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => _handleDelete(item),
      child: Card(
        child: InkWell(
          key: Key('exp_item_card_${item.id}'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openItemDetail(item),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'ATA ${item.ataCode}',
                        style: const TextStyle(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormatter.toUiDate(item.tarih),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (item.isFromLogbook) ...[
                      const LogbookSourceBadge(),
                      const SizedBox(width: 6),
                    ],
                    if (item.isIncomplete)
                      IncompleteBadge(label: s.incompleteBadge),
                    if (item.photos.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.photo_camera_outlined,
                        size: 16,
                        color: Colors.grey.shade600,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (item.acReg.isNotEmpty) item.acReg,
                    if (item.acModel.isNotEmpty) item.acModel,
                    if (item.location.isNotEmpty) item.location,
                    if (item.refNo.isNotEmpty) item.refNo,
                    if (item.durationHours != null)
                      '${item.durationHours!.toStringAsFixed(1)} h',
                    if (item.supervisorName != null &&
                        item.supervisorName!.isNotEmpty)
                      item.supervisorName!,
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
