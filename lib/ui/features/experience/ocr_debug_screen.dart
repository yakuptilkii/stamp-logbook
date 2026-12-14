import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/share_helper.dart';
import '../../../data/services/ocr_service.dart';
import '../../../data/services/task_card_extractor.dart';
import '../../../data/services/task_card_scanner_service.dart';

/// Tarama zincirinin her halkasını ve satır konumlarını (sol, üst, sağ, alt)
/// gösteren teşhis ekranı (Faz 6 & Rapor "Senden gerekenler").
class OcrDebugScreen extends StatelessWidget {
  final String imagePath;
  final OcrResult ocr;
  final TaskCardExtractionResult extraction;
  final DocumentExtractionResult? documentExtraction;

  const OcrDebugScreen({
    super.key,
    required this.imagePath,
    required this.ocr,
    required this.extraction,
    this.documentExtraction,
  });

  DocumentExtractionResult get _doc =>
      documentExtraction ??
      DocumentExtractionResult(
        documentType: extraction.documentType,
        detectedProfile: extraction.detectedProfile,
        items: [extraction],
      );

  String _jsonReport() {
    final payload = TaskCardScannerService.sessionToDebugJson(
      ocr: ocr,
      documentExtraction: _doc,
    );
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String _textReport() {
    final linePositions = [
      for (var i = 0; i < ocr.lines.length; i++)
        '[${i + 1}] (${ocr.lines[i].box.left.toStringAsFixed(0)}, '
            '${ocr.lines[i].box.top.toStringAsFixed(0)}, '
            '${ocr.lines[i].box.right.toStringAsFixed(0)}, '
            '${ocr.lines[i].box.bottom.toStringAsFixed(0)}) ${ocr.lines[i].text}',
    ];
    return [
      '== LOG ==',
      ...ocr.log,
      if (ocr.imageWidth > 0)
        'GORSEL: ${ocr.imageWidth}x${ocr.imageHeight} px, '
            'dondurme=${ocr.appliedRotationDegrees} deg, '
            'netlik=${ocr.sharpnessScore?.toStringAsFixed(1) ?? '-'}',
      if (ocr.qualityWarning != null) 'KALITE UYARISI: ${ocr.qualityWarning}',
      if (ocr.hasError) 'HATA KODU: ${ocr.errorCode} — ${ocr.errorMessage}',
      '',
      '== SATIR KONUMLARI (sol, ust, sag, alt) ==',
      ...linePositions,
      '',
      '== AYIKLANAN ALANLAR (JSON) ==',
      _jsonReport(),
    ].join('\n');
  }

  Future<void> _shareJson(BuildContext context) async {
    final shareOrigin = computeShareOrigin(context);
    try {
      final jsonText = _jsonReport();
      final outPath = p.join(
        Directory.systemTemp.path,
        'stamp_ocr_debug_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await File(outPath).writeAsString(jsonText, flush: true);
      await shareSafely(
        sharePositionOrigin: shareOrigin,
        files: [XFile(outPath)],
        title: 'STAMP OCR Teşhis Çıktısı (JSON)',
      );
    } catch (e) {
      if (context.mounted) {
        await Clipboard.setData(ClipboardData(text: _jsonReport()));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Paylaşılamadı ($e), JSON panoya kopyalandı')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12);
    final doc = _doc;
    final displayPath = ocr.effectiveImagePath ?? imagePath;
    final file = File(MlKitOcrService.normalizePath(displayPath));

    return Scaffold(
      appBar: AppBar(
        title: const Text('OCR Teşhis'),
        actions: [
          IconButton(
            key: const Key('ocr_debug_share_json_btn'),
            tooltip: 'Çıktıyı paylaş (JSON)',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareJson(context),
          ),
          IconButton(
            key: const Key('ocr_debug_copy_btn'),
            tooltip: 'Raporu kopyala',
            icon: const Icon(Icons.copy_all_rounded),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _textReport()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Teşhis raporu kopyalandı')),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (file.existsSync())
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                file,
                height: 180,
                fit: BoxFit.contain,
                cacheWidth: 800,
              ),
            ),
          const SizedBox(height: 12),
          if (ocr.hasError)
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '${ocr.errorCode}: ${ocr.errorMessage}',
                  style: TextStyle(
                    color: Colors.red.shade800,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (ocr.qualityWarning != null)
            Card(
              color: Colors.amber.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  ocr.qualityWarning!,
                  style: TextStyle(
                    color: Colors.amber.shade900,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          _section('Görsel & Profil Özeti'),
          Text(
            'Profil: ${doc.detectedProfile} (${doc.documentType.name})\n'
            'Boyut: ${ocr.imageWidth}×${ocr.imageHeight} px · '
            'Döndürme: ${ocr.appliedRotationDegrees}° · '
            'Netlik: ${ocr.sharpnessScore?.toStringAsFixed(1) ?? '-'}\n'
            'Geçerli madde sayısı: ${doc.items.length}',
            style: mono,
          ),
          if (doc.ignoredBlockReasons.isNotEmpty) ...[
            _section('Atlanan Bloklar'),
            ...doc.ignoredBlockReasons.map((r) => Text('• $r', style: mono)),
          ],
          _section('Zincir Logu'),
          ...ocr.log.map((l) => Text(l, style: mono)),
          for (var i = 0; i < doc.items.length; i++) ...[
            _section(
              doc.items.length > 1
                  ? 'Ayıklanan Alanlar — Madde ${doc.items[i].itemIndex}'
                  : 'Ayıklanan Alanlar',
            ),
            ...TaskCardScannerService.extractionToJson(doc.items[i])
                .entries
                .map((e) {
              final v = e.value;
              String text;
              if (v is Map) {
                final val = v['value'];
                if (val == null) {
                  text = '— (boş)';
                } else {
                  final conf = (v['conf'] as double).toStringAsFixed(2);
                  final band = v['band'];
                  final repair = v['repairNote'];
                  text = '$val  [$band · $conf]'
                      '${repair != null ? ' · $repair' : ''}';
                }
              } else {
                text = '$v';
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 118,
                      child: Text(
                        e.key,
                        style: mono.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(child: Text(text, style: mono)),
                  ],
                ),
              );
            }),
          ],
          _section('Satır Konumları (${ocr.lines.length} satır · sol, üst, sağ, alt)'),
          if (ocr.lines.isEmpty)
            const Text('(konum bilgisi yok — düz metin modu)', style: mono)
          else
            ...List.generate(ocr.lines.length, (idx) {
              final line = ocr.lines[idx];
              final b = line.box;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 1.5),
                child: SelectableText(
                  '[${idx + 1}] (${b.left.toStringAsFixed(0)}, '
                  '${b.top.toStringAsFixed(0)}, '
                  '${b.right.toStringAsFixed(0)}, '
                  '${b.bottom.toStringAsFixed(0)})  ${line.text}',
                  style: mono,
                ),
              );
            }),
          _section('Ham Metin (ML Kit, ${ocr.blockCount} blok)'),
          SelectableText(
            ocr.rawText.isEmpty ? '(ham metin boş)' : ocr.rawText,
            style: mono,
          ),
          _section('Satır Metni (${ocr.lineCount} satır, konuma göre)'),
          SelectableText(
            ocr.rowText.isEmpty ? '(boş)' : ocr.rowText,
            style: mono,
          ),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
      );
}
