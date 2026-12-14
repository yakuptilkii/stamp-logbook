import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/services/ocr_service.dart';
import '../../data/services/task_card_extractor.dart';
import '../core/app_theme.dart';

/// Faz 5: Alana dokununca belgede o değerin okunduğu bölgeyi büyütülmüş olarak
/// gösterir; kullanıcı ham okunan değerle karşılaştırıp onaylar ya da
/// belgedeki başka bir satıra dokunarak alanı hızlıca düzeltir.
class ScanRegionInspectorSheet extends StatefulWidget {
  final String fieldLabel;
  final String currentValue;
  final ScannedFieldResult<dynamic>? fieldResult;
  final String? imagePath;
  final OcrResult? ocrResult;

  const ScanRegionInspectorSheet({
    super.key,
    required this.fieldLabel,
    required this.currentValue,
    required this.fieldResult,
    required this.imagePath,
    required this.ocrResult,
  });

  @override
  State<ScanRegionInspectorSheet> createState() =>
      _ScanRegionInspectorSheetState();
}

class _ScanRegionInspectorSheetState extends State<ScanRegionInspectorSheet> {
  late final TextEditingController _valueCtrl;
  ui.Rect? _activeBox;
  bool _showFullPagePicker = false;

  @override
  void initState() {
    super.initState();
    _valueCtrl = TextEditingController(text: widget.currentValue);
    _activeBox = widget.fieldResult?.sourceBox;
    if (_activeBox == null) {
      _showFullPagePicker = true;
    }
  }

  @override
  void dispose() {
    _valueCtrl.dispose();
    super.dispose();
  }

  void _assignLine(OcrLine line) {
    setState(() {
      _valueCtrl.text = line.text.trim();
      _activeBox = line.box;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ocr = widget.ocrResult;
    final path = ocr?.effectiveImagePath ?? widget.imagePath;
    final imgFile =
        path != null ? File(MlKitOcrService.normalizePath(path)) : null;
    final hasFile = imgFile != null && imgFile.existsSync();
    final hasGeometry =
        hasFile && ocr != null && ocr.imageWidth > 0 && ocr.imageHeight > 0;

    final fieldRes = widget.fieldResult;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 14,
          bottom: math.max(16, MediaQuery.of(context).viewInsets.bottom + 12),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.manage_search_rounded,
                    color: AppTheme.primaryBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.fieldLabel,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (hasGeometry && ocr.lines.isNotEmpty)
                    TextButton.icon(
                      key: const Key('inspector_toggle_page_btn'),
                      onPressed: () {
                        setState(
                          () => _showFullPagePicker = !_showFullPagePicker,
                        );
                      },
                      icon: Icon(
                        _showFullPagePicker
                            ? Icons.zoom_in_rounded
                            : Icons.touch_app_outlined,
                        size: 18,
                      ),
                      label: Text(
                        _showFullPagePicker
                            ? 'Bölgeyi Büyüt'
                            : 'Sayfadan Seç',
                      ),
                    ),
                ],
              ),
              if (fieldRes?.sourceText != null ||
                  fieldRes?.repairNote != null) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade600),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fieldRes?.sourceText != null)
                        Text(
                          'Belgeden ham okunan: "${fieldRes!.sourceText}"',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (fieldRes?.repairNote != null)
                        Text(
                          'Onarım / Not: ${fieldRes!.repairNote}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.amber.shade900,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              if (hasGeometry)
                Container(
                  height: _showFullPagePicker ? 260 : 165,
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade400),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _showFullPagePicker
                      ? _InteractivePageLinePicker(
                          imageFile: imgFile,
                          imageWidth: ocr.imageWidth.toDouble(),
                          imageHeight: ocr.imageHeight.toDouble(),
                          lines: ocr.lines,
                          highlightedBox: _activeBox,
                          onSelectLine: _assignLine,
                        )
                      : _ZoomedFieldCropView(
                          imageFile: imgFile,
                          imageWidth: ocr.imageWidth.toDouble(),
                          imageHeight: ocr.imageHeight.toDouble(),
                          focusBox: _activeBox ??
                              ui.Rect.fromLTWH(
                                0,
                                0,
                                ocr.imageWidth.toDouble(),
                                ocr.imageHeight.toDouble() * 0.4,
                              ),
                        ),
                )
              else if (hasFile)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    imgFile,
                    height: 150,
                    fit: BoxFit.contain,
                    cacheWidth: 1200,
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('inspector_value_input'),
                controller: _valueCtrl,
                decoration: const InputDecoration(
                  labelText: 'Onaylanacak değer',
                  helperText:
                      'Değeri buradan düzeltebilir veya belgedeki başka bir satıra dokunabilirsin.',
                ),
              ),
              if (ocr != null && ocr.lines.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Belgedeki satırlardan hızlı seç:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: ocr.lines.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, idx) {
                      final l = ocr.lines[idx];
                      final isCurrent = _activeBox == l.box;
                      return Center(
                        child: ActionChip(
                          key: Key('inspector_ocr_line_$idx'),
                          backgroundColor: isCurrent
                              ? AppTheme.primaryBlue.withValues(alpha: 0.16)
                              : null,
                          side: isCurrent
                              ? const BorderSide(color: AppTheme.primaryBlue)
                              : null,
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(
                              l.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          onPressed: () => _assignLine(l),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Vazgeç'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      key: const Key('inspector_confirm_btn'),
                      onPressed: () =>
                          Navigator.of(context).pop(_valueCtrl.text.trim()),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Değeri Onayla'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Görselin yalnızca [focusBox] çevresini kırpıp büyüterek gösterir.
class _ZoomedFieldCropView extends StatelessWidget {
  final File imageFile;
  final double imageWidth;
  final double imageHeight;
  final ui.Rect focusBox;

  const _ZoomedFieldCropView({
    required this.imageFile,
    required this.imageWidth,
    required this.imageHeight,
    required this.focusBox,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final vw = constraints.maxWidth;
        final vh = constraints.maxHeight;
        final padX = math.max(90.0, focusBox.width * 0.65);
        final padY = math.max(55.0, focusBox.height * 1.4);

        final roiLeft = math.max(0.0, focusBox.left - padX);
        final roiTop = math.max(0.0, focusBox.top - padY);
        final roiRight = math.min(imageWidth, focusBox.right + padX);
        final roiBottom = math.min(imageHeight, focusBox.bottom + padY);
        final roiW = math.max(40.0, roiRight - roiLeft);
        final roiH = math.max(40.0, roiBottom - roiTop);

        final scale = math.min(vw / roiW, vh / roiH);
        final scaledW = imageWidth * scale;
        final scaledH = imageHeight * scale;
        final roiCenterX = (roiLeft + roiRight) * 0.5 * scale;
        final roiCenterY = (roiTop + roiBottom) * 0.5 * scale;
        final dx = vw * 0.5 - roiCenterX;
        final dy = vh * 0.5 - roiCenterY;

        final boxInViewport = ui.Rect.fromLTRB(
          focusBox.left * scale + dx,
          focusBox.top * scale + dy,
          focusBox.right * scale + dx,
          focusBox.bottom * scale + dy,
        );

        return Stack(
          children: [
            Positioned(
              left: dx,
              top: dy,
              width: scaledW,
              height: scaledH,
              child: Image.file(
                imageFile,
                fit: BoxFit.fill,
                cacheWidth: 1200,
                gaplessPlayback: true,
              ),
            ),
            Positioned.fromRect(
              rect: boxInViewport.inflate(3),
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.amberAccent, width: 2.2),
                    borderRadius: BorderRadius.circular(4),
                    color: Colors.amber.withValues(alpha: 0.16),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Tam sayfada tanınan satır kutularını tıklanabilir olarak çizer.
class _InteractivePageLinePicker extends StatelessWidget {
  final File imageFile;
  final double imageWidth;
  final double imageHeight;
  final List<OcrLine> lines;
  final ui.Rect? highlightedBox;
  final ValueChanged<OcrLine> onSelectLine;

  const _InteractivePageLinePicker({
    required this.imageFile,
    required this.imageWidth,
    required this.imageHeight,
    required this.lines,
    required this.highlightedBox,
    required this.onSelectLine,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final scale = math.min(
          constraints.maxWidth / imageWidth,
          constraints.maxHeight / imageHeight,
        );
        final dispW = imageWidth * scale;
        final dispH = imageHeight * scale;
        final offsetX = (constraints.maxWidth - dispW) * 0.5;
        final offsetY = (constraints.maxHeight - dispH) * 0.5;

        return InteractiveViewer(
          minScale: 1.0,
          maxScale: 4.0,
          child: Stack(
            children: [
              Positioned(
                left: offsetX,
                top: offsetY,
                width: dispW,
                height: dispH,
                child: Image.file(
                  imageFile,
                  fit: BoxFit.fill,
                  cacheWidth: 1200,
                ),
              ),
              for (final line in lines)
                Positioned(
                  left: offsetX + line.box.left * scale,
                  top: offsetY + line.box.top * scale,
                  width: math.max(12.0, line.box.width * scale),
                  height: math.max(12.0, line.box.height * scale),
                  child: GestureDetector(
                    onTap: () => onSelectLine(line),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: highlightedBox == line.box
                              ? Colors.amberAccent
                              : Colors.lightBlueAccent.withValues(alpha: 0.7),
                          width: highlightedBox == line.box ? 2 : 1,
                        ),
                        color: highlightedBox == line.box
                            ? Colors.amber.withValues(alpha: 0.28)
                            : Colors.lightBlue.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
