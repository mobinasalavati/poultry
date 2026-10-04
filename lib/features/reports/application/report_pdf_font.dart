import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loads a TrueType font for the PDF export so that the zero-width
/// non-joiner (U+200C) renders invisibly.
///
/// Vazirmatn gives U+200C (the Persian half-space, as in «مقایسه‌ی») a real,
/// drawn editor-marker glyph, and the `pdf` package has no default-ignorable
/// handling, so it paints that marker over the neighbouring letters. The
/// shaping itself is correct (the letters before and after a U+200C already
/// take their non-joined forms), only the glyph is wrong, so U+200C is
/// pointed at the font's zero-advance, empty U+200B glyph. Text, and the
/// stored data it comes from, are not changed.
pw.Font loadPdfFont(ByteData data) => _InvisibleZwnjTtfFont(data);

/// The code point whose glyph in Vazirmatn is a visible marker, not empty.
const _zeroWidthNonJoiner = 0x200C;

/// The font's own empty zero-advance glyph, borrowed for it (zero-width space).
const _emptyGlyphSource = 0x200B;

class _InvisibleZwnjTtfFont extends pw.TtfFont {
  _InvisibleZwnjTtfFont(super.data);

  @override
  PdfFont buildFont(PdfDocument pdfDocument) {
    final built = super.buildFont(pdfDocument);
    if (built is PdfTtfFont) {
      final glyphs = built.font.charToGlyphIndexMap;
      final empty = glyphs[_emptyGlyphSource];
      if (empty != null) glyphs[_zeroWidthNonJoiner] = empty;
    }
    return built;
  }
}
