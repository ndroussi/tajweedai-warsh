import 'package:flutter/material.dart';

import '../models/highlight_verse.dart';
import '../services/mushaf_font_controller.dart';
import '../services/mushaf_text.dart';
import '../services/quran_repository.dart';
import '../tajweed/warsh_tajweed.dart';
import '../tajweed/warsh_tajweed_colors.dart';

/// The text style of a mushaf typeface (KFGQPC Warsh 3.0 by default).
TextStyle warshTextStyle({
  required double fontSize,
  Color? color,
  MushafFont font = MushafFont.kfgqpcV3,
}) =>
    TextStyle(
      fontFamily: font.family,
      fontFamilyFallback: font.fallback.isEmpty ? null : font.fallback,
      package: 'qcf_quran_plus',
      fontSize: fontSize,
      color: color,
    );

/// [text] as spans: the verse numbers in [font]'s verse-number family when
/// it has one, each character in its tajweed colour from [tajweed] (one
/// per UTF-16 unit) when given, everything else in the inherited style.
TextSpan _mushafSpan(
  String text,
  MushafFont font,
  TextStyle style, {
  List<WarshTajweed?>? tajweed,
  bool isDark = false,
}) {
  final family = font.verseNumberFamily;
  final colours =
      tajweed != null && tajweed.length == text.length ? tajweed : null;
  if (family == null && colours == null) {
    return TextSpan(text: text, style: style);
  }
  final numberStyle = family == null
      ? null
      : TextStyle(fontFamily: family, package: 'qcf_quran_plus');
  bool isDigit(int i) {
    final c = text.codeUnitAt(i);
    return c >= 0x0660 && c <= 0x0669;
  }

  final children = <TextSpan>[];
  var start = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i < text.length &&
        colours?[i] == colours?[start] &&
        (numberStyle == null || isDigit(i) == isDigit(start))) {
      continue;
    }
    final rule = colours?[start];
    var runStyle = numberStyle != null && isDigit(start) ? numberStyle : null;
    if (rule != null) {
      runStyle = (runStyle ?? const TextStyle())
          .copyWith(color: rule.colorFor(isDark: isDark));
    }
    children.add(TextSpan(text: text.substring(start, i), style: runStyle));
    start = i;
  }
  return TextSpan(style: style, children: children);
}

/// The ink colour of the mushaf text.
Color mushafInkColor(bool isDark) =>
    isDark ? const Color(0xFFEDE6D6) : const Color(0xFF1B1B1B);

/// One mushaf page drawn from its text in the chosen mushaf font
/// ([MushafFontController]), line by
/// line as the printed page has it, with verse highlights painted under
/// the text and verse taps and long presses resolved from the text layout.
class MushafTextPage extends StatefulWidget {
  /// The 1-based page number.
  final int pageNumber;

  /// Verse highlights; those on other pages are ignored.
  final List<HighlightVerse> highlights;

  /// Whether dark mode is active.
  final bool isDark;

  /// Called when a verse is tapped.
  final void Function(int surah, int verse)? onVerseTap;

  /// Called when a verse is long-pressed.
  final void Function(int surah, int verse, LongPressStartDetails details)?
      onLongPress;

  /// Called when the page is tapped away from any verse.
  final VoidCallback? onEmptyTap;

  /// Optional header shown above the page.
  final Widget? header;

  /// Optional footer shown right under the page text, where the printed
  /// mushaf has its page number. It gets [footerHeight] of height.
  final Widget? footer;

  /// The height kept for [footer].
  final double footerHeight;

  /// Creates a [MushafTextPage].
  const MushafTextPage({
    super.key,
    required this.pageNumber,
    required this.highlights,
    required this.isDark,
    this.onVerseTap,
    this.onLongPress,
    this.onEmptyTap,
    this.header,
    this.footer,
    this.footerHeight = 26,
  });

  @override
  State<MushafTextPage> createState() => _MushafTextPageState();
}

class _MushafTextPageState extends State<MushafTextPage> {
  _PageLayout? _layout;

  _PageLayout _layoutFor(
    Size size,
    double textScale,
    MushafFont font,
    bool tajweed,
  ) {
    final cached = _layout;
    if (cached != null &&
        cached.font == font &&
        cached.tajweed == tajweed &&
        cached.size == size &&
        cached.isDark == widget.isDark &&
        cached.pageNumber == widget.pageNumber &&
        cached.textScale == textScale) {
      return cached;
    }
    cached?.dispose();
    return _layout = _PageLayout.build(
      page:
          QuranRepository.instance.pageTextOf(widget.pageNumber, font.edition),
      font: font,
      size: size,
      isDark: widget.isDark,
      textScale: textScale,
      tajweed: tajweed,
    );
  }

  @override
  void dispose() {
    _layout?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        MushafFontController.instance,
        WarshTajweedController.instance,
      ]),
      builder: (context, _) => _buildPage(
        context,
        MushafFontController.instance.value,
        WarshTajweedController.instance.value,
      ),
    );
  }

  Widget _buildPage(BuildContext context, MushafFont font, bool tajweed) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final page = LayoutBuilder(
      builder: (context, constraints) {
        final footerSpace = widget.footer == null ? 0.0 : widget.footerHeight;
        final width = constraints.maxWidth;
        final room = constraints.maxHeight.isFinite
            ? (constraints.maxHeight - footerSpace).clamp(0.0, double.infinity)
            : double.infinity;
        final height = room < width * _PageLayout.aspectRatio
            ? room.toDouble()
            : width * _PageLayout.aspectRatio;
        final layout =
            _layoutFor(Size(width, height), textScale, font, tajweed);
        final ink = mushafInkColor(widget.isDark);
        final text = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final v = layout.verseAt(d.localPosition);
            if (v != null && widget.onVerseTap != null) {
              widget.onVerseTap!(v.surah, v.ayah);
            } else {
              widget.onEmptyTap?.call();
            }
          },
          onLongPressStart: (d) {
            final v = layout.verseAt(d.localPosition);
            if (v != null) widget.onLongPress?.call(v.surah, v.ayah, d);
          },
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PagePainter(
                      layout: layout,
                      highlights: widget.highlights,
                    ),
                  ),
                ),
                for (final title in layout.titles)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: title.top,
                    height: title.height,
                    child: _SurahTitle(
                      text: title.text,
                      font: font,
                      fontSize: layout.fontSize,
                      color: ink,
                    ),
                  ),
              ],
            ),
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            text,
            if (widget.footer != null)
              SizedBox(
                width: width,
                height: footerSpace,
                child: Center(child: widget.footer),
              ),
          ],
        );
      },
    );
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          children: [
            if (widget.header != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: widget.header!,
              ),
            Expanded(child: Center(child: page)),
          ],
        ),
      ),
    );
  }
}

/// A surah title: the banner with the surah name over it.
class _SurahTitle extends StatelessWidget {
  const _SurahTitle({
    required this.text,
    required this.font,
    required this.fontSize,
    required this.color,
  });

  final String text;
  final MushafFont font;
  final double fontSize;
  final Color color;

  static const double _bannerAspect = 3421 / 403;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        var h = c.maxHeight * 0.94;
        var w = h * _bannerAspect;
        if (w > c.maxWidth) {
          w = c.maxWidth;
          h = w / _bannerAspect;
        }
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Image.asset(
                  'assets/surah_banner.png',
                  package: 'qcf_quran_plus',
                  width: w,
                  height: h,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
                Text(
                  text,
                  textDirection: TextDirection.rtl,
                  textScaler: TextScaler.noScaling,
                  maxLines: 1,
                  style: warshTextStyle(
                    fontSize: (h * 0.46).clamp(8.0, fontSize),
                    color: color,
                    font: font,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A laid-out line of verse text (or the basmala).
class _TextLine {
  _TextLine({
    required this.painter,
    required this.offset,
    required this.top,
    required this.height,
    required this.pieces,
    this.tints = const [],
  });

  final TextPainter painter;

  /// Tajweed colours laid over coloured letters, in the painter's
  /// coordinates. Painted onto the glyphs only.
  final List<({Rect rect, Color color})> tints;

  /// Where [painter] is painted.
  final Offset offset;

  /// The line's band on the page.
  final double top;
  final double height;

  /// The verse pieces, with their character ranges in the painter's text.
  final List<({MushafPiece piece, int start, int end})> pieces;
}

class _TitleSlot {
  const _TitleSlot(this.text, this.top, this.height);
  final String text;
  final double top;
  final double height;
}

/// The layout of one page at one size: a fixed font size for every page,
/// lines justified by widening the word gaps.
class _PageLayout {
  _PageLayout._({
    required this.font,
    required this.pageNumber,
    required this.size,
    required this.isDark,
    required this.textScale,
    required this.tajweed,
    required this.fontSize,
    required this.lines,
    required this.titles,
  });

  final MushafFont font;
  final bool tajweed;
  final int pageNumber;
  final Size size;
  final bool isDark;
  final double textScale;
  final double fontSize;
  final List<_TextLine> lines;
  final List<_TitleSlot> titles;

  /// The tallest a page gets, as height over width: a printed page's
  /// proportions, so the lines don't spread over a tall screen.
  static const double aspectRatio = 1.55;

  /// The widest extra space between two words, in ems.
  static const double maxGapEms = 0.9;

  /// How much a short line's font may grow to fill its width.
  static const double maxLineGrowth = 1.06;

  /// Line spacing, in font sizes, below which the font gets smaller to
  /// leave room for the marks above and below the letters.
  static const double minLineSpacing = 1.5;

  static _PageLayout build({
    required MushafPageText page,
    required MushafFont font,
    required Size size,
    required bool isDark,
    required double textScale,
    required bool tajweed,
  }) {
    final width = size.width;
    final band = size.height / MushafPageText.linesPerPage;
    final scale = textScale.clamp(1.0, 1.15);
    // A typical full line (MushafFont.referenceLineEms) fills the width; a
    // wider line shrinks to fit, a narrower one is justified.
    final fontSize = ((width / font.referenceLineEms) * scale)
        .clamp(0.0, band / minLineSpacing)
        .toDouble();
    final ink = mushafInkColor(isDark);
    // Short pages (the first two) sit in the middle of the frame.
    final top0 = (size.height - page.lines.length * band) / 2;
    final repo = QuranRepository.instance;
    final lines = <_TextLine>[];
    final titles = <_TitleSlot>[];

    TextPainter paint(
      String text,
      List<WarshTajweed?>? colours,
      double size,
      double wordSpacing,
    ) =>
        TextPainter(
          text: _mushafSpan(
            text,
            font,
            warshTextStyle(fontSize: size, color: ink, font: font)
                .copyWith(wordSpacing: wordSpacing),
            tajweed: colours,
            isDark: isDark,
          ),
          textDirection: TextDirection.rtl,
          textScaler: TextScaler.noScaling,
          maxLines: 1,
        )..layout();

    for (var i = 0; i < page.lines.length; i++) {
      final line = page.lines[i];
      final top = top0 + i * band;
      if (line.kind == MushafLineKind.surahTitle) {
        titles.add(_TitleSlot(line.text, top, band));
        continue;
      }
      final text = line.fullText;
      final colours = tajweed ? _lineTajweed(page, i, line, font) : null;
      // Marks take their colour from the text style; letters get it from a
      // tint over their glyphs (see [_tintsOf]), as the font joins some
      // letters into one glyph that a text style can't split.
      final markColours = colours == null ? null : _marksOnly(text, colours);
      var painter = paint(text, markColours, fontSize, 0);
      final natural = painter.width;
      var centered = line.centered || line.kind == MushafLineKind.basmala;
      if (!centered && line.kind == MushafLineKind.verses) {
        // The last line of a surah keeps its natural width when short.
        final last = line.pieces.last;
        final endsSurah =
            last.text.endsWith(font.edition.verseEndMark(last.ayah)) &&
                last.ayah == repo.atlas.surah(last.surah).ayahCount;
        if (endsSurah && natural < width * 0.85) centered = true;
      }
      if (natural > width) {
        painter.dispose();
        painter = paint(text, markColours, fontSize * width / natural, 0);
      } else if (!centered) {
        // A short line grows by up to [maxLineGrowth] first, so less of the
        // gap goes into the spaces between words.
        final grow = (width / natural).clamp(1.0, maxLineGrowth).toDouble();
        final size = fontSize * grow;
        final gaps = ' '.allMatches(text).length;
        painter.dispose();
        painter = paint(text, markColours, size, 0);
        if (gaps > 0 && painter.width < width) {
          // A line too short to fill the width with modest gaps stays
          // narrower and is centered.
          final spacing =
              ((width - painter.width) / gaps).clamp(0.0, size * maxGapEms);
          painter.dispose();
          painter = paint(text, markColours, size, spacing);
        }
      }
      final pieces = <({MushafPiece piece, int start, int end})>[];
      var at = 0;
      for (final p in line.pieces) {
        pieces.add((piece: p, start: at, end: at + p.text.length));
        at += p.text.length + 1;
      }
      lines.add(
        _TextLine(
          painter: painter,
          offset: Offset(
            (width - painter.width) / 2,
            top + (band - painter.height) / 2,
          ),
          top: top,
          height: band,
          pieces: pieces,
          tints: colours == null
              ? const []
              : _tintsOf(text, colours, painter, band, isDark),
        ),
      );
    }
    return _PageLayout._(
      font: font,
      pageNumber: page.pageNumber,
      size: size,
      isDark: isDark,
      textScale: textScale,
      tajweed: tajweed,
      fontSize: fontSize,
      lines: lines,
      titles: titles,
    );
  }

  /// [colours] with the letters left plain: only the marks keep theirs.
  static List<WarshTajweed?> _marksOnly(
    String text,
    List<WarshTajweed?> colours,
  ) =>
      [
        for (var i = 0; i < colours.length; i++)
          WarshTajweedAnnotator.isMark(text.codeUnitAt(i)) ? colours[i] : null,
      ];

  /// The tints that colour the letters of [text] laid out in [painter]: a
  /// band as tall as the line over each run of letters of one colour.
  static List<({Rect rect, Color color})> _tintsOf(
    String text,
    List<WarshTajweed?> colours,
    TextPainter painter,
    double band,
    bool isDark, {
    bool fullHeight = true,
  }) {
    if (colours.length != text.length) return const [];
    final out = <({Rect rect, Color color})>[];
    var i = 0;
    while (i < text.length) {
      final rule = colours[i];
      final isLetter = WarshTajweedAnnotator.isLetter(text.codeUnitAt(i));
      if (rule == null || !isLetter) {
        i++;
        continue;
      }
      // the letter, its marks, and any following letters of the same colour
      var end = i + 1;
      while (end < text.length &&
          colours[end] == rule &&
          (WarshTajweedAnnotator.isMark(text.codeUnitAt(end)) ||
              WarshTajweedAnnotator.isLetter(text.codeUnitAt(end)))) {
        end++;
      }
      final color = rule.colorFor(isDark: isDark);
      for (final b in painter.getBoxesForSelection(
        TextSelection(baseOffset: i, extentOffset: end),
      )) {
        if (b.right <= b.left) continue;
        out.add((
          rect: fullHeight
              ? Rect.fromLTRB(b.left, -band, b.right, painter.height + band)
              : Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
          color: color,
        ));
      }
      i = end;
    }
    return out;
  }

  /// The tajweed colours of [line] (number [index] on [page]), one per
  /// UTF-16 unit of its text.
  static List<WarshTajweed?>? _lineTajweed(
    MushafPageText page,
    int index,
    MushafLine line,
    MushafFont font,
  ) {
    final repo = QuranRepository.instance;
    switch (line.kind) {
      case MushafLineKind.surahTitle:
        return null;
      case MushafLineKind.basmala:
        return repo.tajweedOfLine(page.pageNumber, index, font.edition);
      case MushafLineKind.verses:
        final out = <WarshTajweed?>[];
        for (var p = 0; p < line.pieces.length; p++) {
          if (p > 0) out.add(null);
          final c =
              repo.tajweedOfPiece(page.pageNumber, index, p, font.edition);
          if (c.length != line.pieces[p].text.length) return null;
          out.addAll(c);
        }
        return out;
    }
  }

  /// The bands a verse covers on this page, one per line.
  Iterable<Rect> rectsOf(int surah, int ayah) sync* {
    for (final line in lines) {
      for (final p in line.pieces) {
        if (p.piece.surah != surah || p.piece.ayah != ayah) continue;
        final boxes = line.painter.getBoxesForSelection(
          TextSelection(baseOffset: p.start, extentOffset: p.end),
        );
        if (boxes.isEmpty) continue;
        var left = double.infinity, right = -double.infinity;
        for (final b in boxes) {
          if (b.left < left) left = b.left;
          if (b.right > right) right = b.right;
        }
        yield Rect.fromLTRB(
          line.offset.dx + left - 2,
          line.top + 1,
          line.offset.dx + right + 2,
          line.top + line.height - 1,
        );
      }
    }
  }

  /// The verse under [point], or `null`.
  MushafPiece? verseAt(Offset point) {
    for (final line in lines) {
      if (point.dy < line.top || point.dy >= line.top + line.height) continue;
      if (line.pieces.isEmpty) return null;
      final local = point - line.offset;
      if (local.dx < -8 || local.dx > line.painter.width + 8) return null;
      final pos = line.painter
          .getPositionForOffset(Offset(local.dx, line.painter.height / 2))
          .offset;
      for (final p in line.pieces) {
        if (pos >= p.start && pos <= p.end) return p.piece;
      }
      return line.pieces.last.piece;
    }
    return null;
  }

  void dispose() {
    for (final l in lines) {
      l.painter.dispose();
    }
  }
}

class _PagePainter extends CustomPainter {
  _PagePainter({required this.layout, required this.highlights});

  final _PageLayout layout;
  final List<HighlightVerse> highlights;

  @override
  void paint(Canvas canvas, Size size) {
    for (final h in highlights) {
      final paint = Paint()..color = h.color;
      for (final r in layout.rectsOf(h.surah, h.verseNumber)) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(6)),
          paint,
        );
      }
    }
    for (final line in layout.lines) {
      if (line.tints.isEmpty) {
        line.painter.paint(canvas, line.offset);
        continue;
      }
      // the letters' colours go on the glyphs only: tint inside a layer
      // that holds just this line's text
      final p = line.painter;
      canvas.saveLayer(
        Rect.fromLTWH(
          line.offset.dx - line.height,
          line.offset.dy - line.height,
          p.width + 2 * line.height,
          p.height + 2 * line.height,
        ),
        Paint(),
      );
      p.paint(canvas, line.offset);
      for (final t in line.tints) {
        canvas.drawRect(
          t.rect.shift(line.offset),
          Paint()
            ..color = t.color
            ..blendMode = BlendMode.srcATop,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _PagePainter old) =>
      !identical(old.layout, layout) || !identical(old.highlights, highlights);
}

/// Shows a verse in a mushaf font, as it is printed in the mushaf, followed
/// by its verse number. Uses [font], or the chosen mushaf font
/// ([MushafFontController]) when [font] is `null`.
///
/// Use it wherever a verse's text is shown outside the page view (tafsir,
/// notes, search results). [lineHeight] is the height of one line in
/// logical pixels. [maxLines] limits how many lines are shown.
class AyahText extends StatelessWidget {
  /// The surah number.
  final int surah;

  /// The verse number (Warsh count).
  final int ayah;

  /// Height of one line, in logical pixels.
  final double lineHeight;

  /// At most this many lines; `null` shows the whole verse.
  final int? maxLines;

  /// Whether to draw light ink for a dark background. Defaults to the
  /// theme's brightness.
  final bool? isDark;

  /// The font to draw in; `null` follows the chosen mushaf font.
  final MushafFont? font;

  /// Creates an [AyahText].
  const AyahText({
    super.key,
    required this.surah,
    required this.ayah,
    this.lineHeight = 34,
    this.maxLines,
    this.isDark,
    this.font,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        MushafFontController.instance,
        WarshTajweedController.instance,
      ]),
      builder: (context, _) => _build(
        context,
        font ?? MushafFontController.instance.value,
        WarshTajweedController.instance.value,
      ),
    );
  }

  Widget _build(BuildContext context, MushafFont font, bool tajweed) {
    final repo = QuranRepository.instance;
    if (!repo.isReady) return const SizedBox.shrink();
    final edition =
        repo.hasEdition(font.edition) ? font.edition : MushafTextEdition.v3;
    final drawn = edition == font.edition ? font : MushafFont.kfgqpcV3;
    final dark = isDark ?? Theme.of(context).brightness == Brightness.dark;
    final fontSize = lineHeight / 1.75;
    final text = '${repo.warshTextOf(surah, ayah, edition)} '
        '${edition.verseEndMark(ayah)}';
    List<WarshTajweed?>? colours;
    if (tajweed) {
      const v3 = MushafTextEdition.v3;
      final source =
          '${repo.warshTextOf(surah, ayah)} ${v3.verseEndMark(ayah)}';
      colours = WarshTajweedAnnotator.annotate(source);
      if (edition != v3) {
        colours = WarshTajweedAnnotator.transfer(source, colours, text);
      }
    }
    final style = warshTextStyle(
      fontSize: fontSize,
      color: mushafInkColor(dark),
      font: drawn,
    ).copyWith(height: lineHeight / fontSize);
    if (colours == null) {
      return Semantics(
        label: '$surah:$ayah',
        child: Text.rich(
          _mushafSpan(text, drawn, style),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
        ),
      );
    }
    return Semantics(
      label: '$surah:$ayah',
      child: _TintedVerse(
        span: _mushafSpan(
          text,
          drawn,
          style,
          tajweed: _PageLayout._marksOnly(text, colours),
          isDark: dark,
        ),
        text: text,
        colours: colours,
        isDark: dark,
        maxLines: maxLines,
        textScaler: MediaQuery.textScalerOf(context),
      ),
    );
  }
}

/// A verse in several lines with its letters tinted in their tajweed
/// colours, the way the page draws them (see [_PageLayout._tintsOf]).
class _TintedVerse extends StatelessWidget {
  const _TintedVerse({
    required this.span,
    required this.text,
    required this.colours,
    required this.isDark,
    required this.maxLines,
    required this.textScaler,
  });

  final TextSpan span;
  final String text;
  final List<WarshTajweed?> colours;
  final bool isDark;
  final int? maxLines;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final painter = TextPainter(
          text: span,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
          maxLines: maxLines,
          ellipsis: maxLines == null ? null : '…',
          textScaler: textScaler,
        )..layout(maxWidth: c.maxWidth);
        final tints = _PageLayout._tintsOf(
          text,
          colours,
          painter,
          0,
          isDark,
          fullHeight: false,
        );
        return CustomPaint(
          size: Size(c.maxWidth, painter.height),
          painter: _TintedTextPainter(painter, tints),
        );
      },
    );
  }
}

class _TintedTextPainter extends CustomPainter {
  _TintedTextPainter(this.painter, this.tints);

  final TextPainter painter;
  final List<({Rect rect, Color color})> tints;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());
    painter.paint(canvas, Offset.zero);
    for (final t in tints) {
      canvas.drawRect(
        t.rect,
        Paint()
          ..color = t.color
          ..blendMode = BlendMode.srcATop,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TintedTextPainter old) =>
      !identical(old.painter, painter);
}
