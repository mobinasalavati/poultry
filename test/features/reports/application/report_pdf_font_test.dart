import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:poultryfarm/features/reports/application/report_pdf_font.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const zwnj = 0x200C;
  const zwsp = 0x200B;

  for (final name in ['Regular', 'Bold']) {
    group('Vazirmatn-$name', () {
      Future<PdfTtfFont> build(pw.Font Function(ByteData) make) async {
        final data = await rootBundle.load('assets/fonts/Vazirmatn-$name.ttf');
        final context = pw.Context(document: PdfDocument());
        return make(data).getFont(context) as PdfTtfFont;
      }

      test('the stock font draws a visible glyph for ZWNJ (the defect)', () async {
        final stock = await build(pw.Font.ttf);

        // Premise of the fix: ZWNJ is not mapped to the empty zero-width glyph.
        expect(
          stock.font.charToGlyphIndexMap[zwnj],
          isNot(stock.font.charToGlyphIndexMap[zwsp]),
        );
      });

      test('loadPdfFont maps ZWNJ to the empty zero-width glyph', () async {
        final font = await build(loadPdfFont);
        final empty = font.font.charToGlyphIndexMap[zwsp]!;

        expect(font.font.charToGlyphIndexMap[zwnj], empty);
        expect(font.glyphMetrics(zwnj).advanceWidth, 0);
      });

      test('loadPdfFont leaves ordinary glyphs alone', () async {
        final stock = await build(pw.Font.ttf);
        final patched = await build(loadPdfFont);

        for (final codePoint in [0x20, 0x0647, 0x06CC, 0x200B]) {
          expect(
            patched.font.charToGlyphIndexMap[codePoint],
            stock.font.charToGlyphIndexMap[codePoint],
          );
        }
      });
    });
  }

  test('a document with ZWNJ text renders through loadPdfFont', () async {
    final font = loadPdfFont(
      await rootBundle.load('assets/fonts/Vazirmatn-Regular.ttf'),
    );
    final doc = pw.Document(theme: pw.ThemeData.withFont(base: font));
    doc.addPage(
      pw.Page(
        textDirection: pw.TextDirection.rtl,
        build: (_) => pw.Text('مقایسه‌ی درآمد و هزینه'),
      ),
    );

    expect(String.fromCharCodes((await doc.save()).take(5)), '%PDF-');
  });
}
