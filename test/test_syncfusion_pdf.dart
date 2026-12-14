import 'dart:io';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  test('Syncfusion PDF loads template and writes text', () async {
    final templateBytes = File('assets/templates/B1.1_Temel_Bakim_Deneyimi_Kayit_Defteri_sablon.pdf').readAsBytesSync();
    expect(templateBytes.isNotEmpty, isTrue);

    final doc = PdfDocument(inputBytes: templateBytes);
    expect(doc.pages.count, equals(27));

    final page = doc.pages[0];
    final size = page.size;
    expect(size.width, closeTo(841.92, 0.5));
    expect(size.height, closeTo(595.32, 0.5));

    final fontBytes = File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync();
    final font = PdfTrueTypeFont(fontBytes, 7);

    // Draw some text on page 0
    page.graphics.drawString(
      '07/11/26',
      font,
      bounds: const Rect.fromLTWH(392.57, 151.46, 45.24, 21.24),
      format: PdfStringFormat(
        alignment: PdfTextAlignment.center,
        lineAlignment: PdfVerticalAlignment.middle,
      ),
    );

    final outBytes = doc.saveSync();
    expect(outBytes.isNotEmpty, isTrue);
    doc.dispose();
  });
}
