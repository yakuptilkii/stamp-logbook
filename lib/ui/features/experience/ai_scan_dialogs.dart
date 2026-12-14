import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_theme.dart';

/// Faz 7 — İlk kullanımda gösterilen AI veri gönderim onayı ve işveren kuralı hatırlatması.
class AiScanConsentDialog extends StatelessWidget {
  final AppStrings strings;

  const AiScanConsentDialog({super.key, required this.strings});

  static Future<bool> show(BuildContext context, AppStrings strings) async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AiScanConsentDialog(strings: strings),
    );
    return res == true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              strings.aiConsentTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        strings.aiConsentBody,
        style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
      ),
      actions: [
        TextButton(
          key: const Key('ai_consent_cancel_btn'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.aiConsentCancelBtn),
        ),
        ElevatedButton(
          key: const Key('ai_consent_accept_btn'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(130, 44),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.aiConsentAcceptBtn),
        ),
      ],
    );
  }
}

/// Faz 5 — Görsel gönderilmeden önce kullanıcının yalnızca ilgili maddeyi /
/// bölgeyi çerçeveleyip kırpmasını sağlayan ekran.
class AiImageCropDialog extends StatefulWidget {
  final String imagePath;
  final AppStrings strings;

  const AiImageCropDialog({
    super.key,
    required this.imagePath,
    required this.strings,
  });

  static Future<ui.Rect?> show(
    BuildContext context, {
    required String imagePath,
    required AppStrings strings,
  }) async {
    return showDialog<ui.Rect>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AiImageCropDialog(
        imagePath: imagePath,
        strings: strings,
      ),
    );
  }

  @override
  State<AiImageCropDialog> createState() => _AiImageCropDialogState();
}

class _AiImageCropDialogState extends State<AiImageCropDialog> {
  double _topFraction = 0.05;
  double _bottomFraction = 0.95;
  double _leftFraction = 0.03;
  double _rightFraction = 0.97;

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final file = File(widget.imagePath);

    return Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F172A),
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(null),
          ),
          title: Text(
            s.aiCropDialogTitle,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          actions: [
            TextButton(
              key: const Key('ai_crop_full_btn'),
              onPressed: () => Navigator.of(context).pop(
                const ui.Rect.fromLTRB(0.0, 0.0, 1.0, 1.0),
              ),
              child: Text(
                s.aiCropUseFullBtn,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: const Color(0xFF1E293B),
              child: Row(
                children: [
                  const Icon(
                    Icons.crop_rounded,
                    color: AppTheme.followUpLightAmber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.aiCropDialogHint,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    final cropRect = Rect.fromLTRB(
                      _leftFraction * w,
                      _topFraction * h,
                      _rightFraction * w,
                      _bottomFraction * h,
                    );
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        if (file.existsSync())
                          Image.file(
                            file,
                            fit: BoxFit.contain,
                            cacheWidth: 1200,
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.image_outlined,
                                size: 64,
                                color: Colors.white38,
                              ),
                            ),
                          )
                        else
                          const Center(
                            child: Icon(
                              Icons.image_outlined,
                              size: 64,
                              color: Colors.white38,
                            ),
                          ),
                        Positioned.fromRect(
                          rect: cropRect,
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: AppTheme.followUpLightAmber,
                                width: 2.5,
                              ),
                              color: AppTheme.followUpLightAmber.withValues(
                                alpha: 0.08,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              color: const Color(0xFF1E293B),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RangeSlider(
                          values: RangeValues(_topFraction, _bottomFraction),
                          min: 0.0,
                          max: 1.0,
                          activeColor: AppTheme.followUpLightAmber,
                          onChanged: (v) {
                            if (v.end - v.start >= 0.15) {
                              setState(() {
                                _topFraction = v.start;
                                _bottomFraction = v.end;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RangeSlider(
                          values: RangeValues(_leftFraction, _rightFraction),
                          min: 0.0,
                          max: 1.0,
                          activeColor: AppTheme.primaryDarkBlue,
                          onChanged: (v) {
                            if (v.end - v.start >= 0.15) {
                              setState(() {
                                _leftFraction = v.start;
                                _rightFraction = v.end;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    key: const Key('ai_crop_confirm_btn'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(
                        ui.Rect.fromLTRB(
                          _leftFraction,
                          _topFraction,
                          _rightFraction,
                          _bottomFraction,
                        ),
                      );
                    },
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(s.aiCropConfirmBtn),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
