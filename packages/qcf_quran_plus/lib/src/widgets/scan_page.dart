import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/highlight_verse.dart';
import '../services/quran_repository.dart';
import '../services/scan_geometry.dart';

/// One mushaf page shown from its scan, with verse highlights painted under
/// the ink and verse taps and long presses resolved from the page geometry.
class ScanPage extends StatelessWidget {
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

  /// Creates a [ScanPage].
  const ScanPage({
    super.key,
    required this.pageNumber,
    required this.highlights,
    required this.isDark,
    this.onVerseTap,
    this.onLongPress,
    this.onEmptyTap,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final geometry = QuranRepository.instance.geometryOf(pageNumber);
    final image = Image.asset(
      scanPageAsset(pageNumber),
      package: 'qcf_quran_plus',
      fit: BoxFit.fill,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
    );
    final page = LayoutBuilder(
      builder: (context, constraints) {
        final scale = _fitScale(geometry, constraints);
        final size = Size(geometry.width * scale, geometry.height * scale);
        ScanVerse? hit(Offset local) => geometry.verseAt(local / scale);
        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final v = hit(d.localPosition);
              if (v == null) {
                onEmptyTap?.call();
              } else if (onVerseTap != null) {
                onVerseTap!(v.surah, v.ayah);
              } else {
                onEmptyTap?.call();
              }
            },
            onLongPressStart: (d) {
              final v = hit(d.localPosition);
              if (v != null) onLongPress?.call(v.surah, v.ayah, d);
            },
            child: SizedBox.fromSize(
              size: size,
              child: CustomPaint(
                painter: _HighlightPainter(
                  geometry: geometry,
                  highlights: highlights,
                  pageNumber: pageNumber,
                  scale: scale,
                ),
                child: isDark
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix(
                          scanDarkModeMatrix,
                        ),
                        child: image,
                      )
                    : image,
              ),
            ),
          ),
        );
      },
    );
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          children: [
            if (header != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: header!,
              ),
            Expanded(child: page),
          ],
        ),
      ),
    );
  }

  static double _fitScale(ScanPageGeometry g, BoxConstraints c) {
    final sw = c.maxWidth / g.width;
    final sh = c.maxHeight.isFinite ? c.maxHeight / g.height : sw;
    return sw < sh ? sw : sh;
  }
}

class _HighlightPainter extends CustomPainter {
  _HighlightPainter({
    required this.geometry,
    required this.highlights,
    required this.pageNumber,
    required this.scale,
  });

  final ScanPageGeometry geometry;
  final List<HighlightVerse> highlights;
  final int pageNumber;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    for (final h in highlights) {
      final segments = geometry.segmentsOf(h.surah, h.verseNumber);
      if (segments.isEmpty) continue;
      final paint = Paint()..color = h.color;
      for (final s in segments) {
        final r = geometry.segmentRect(s);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(
              r.left * scale,
              r.top * scale,
              r.right * scale,
              r.bottom * scale,
            ),
            Radius.circular(6 * scale),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HighlightPainter old) =>
      old.pageNumber != pageNumber ||
      old.scale != scale ||
      !identical(old.highlights, highlights);
}

/// Shows a verse as it is printed in the mushaf: the rows it covers, cut
/// from the page scan and stacked right-aligned.
///
/// Use it wherever a verse's text is shown outside the page view (tafsir,
/// notes, search results). [lineHeight] is the height of one printed row in
/// logical pixels; the rows shrink to fit a narrower width. [maxLines]
/// limits how many rows are shown.
class AyahScanText extends StatefulWidget {
  /// The surah number.
  final int surah;

  /// The verse number (Warsh count).
  final int ayah;

  /// Height of one printed row, in logical pixels.
  final double lineHeight;

  /// At most this many rows; `null` shows the whole verse.
  final int? maxLines;

  /// Whether to draw light ink for a dark background. Defaults to the
  /// theme's brightness.
  final bool? isDark;

  /// Creates an [AyahScanText].
  const AyahScanText({
    super.key,
    required this.surah,
    required this.ayah,
    this.lineHeight = 34,
    this.maxLines,
    this.isDark,
  });

  @override
  State<AyahScanText> createState() => _AyahScanTextState();
}

class _AyahScanTextState extends State<AyahScanText> {
  final Map<int, ui.Image> _images = {};

  List<(int page, ScanSegment segment)> get _rows {
    final repo = QuranRepository.instance;
    final out = <(int, ScanSegment)>[];
    for (final p in repo.scanPagesOf(widget.surah, widget.ayah)) {
      for (final s
          in repo.geometryOf(p).segmentsOf(widget.surah, widget.ayah)) {
        out.add((p, s));
      }
    }
    final max = widget.maxLines;
    return max == null || out.length <= max ? out : out.sublist(0, max);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AyahScanText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.surah != widget.surah || oldWidget.ayah != widget.ayah) {
      _images.clear();
      _load();
    }
  }

  void _load() {
    if (!QuranRepository.instance.isReady) return;
    for (final p in {for (final r in _rows) r.$1}) {
      _ScanImageCache.load(p).then((img) {
        if (mounted) setState(() => _images[p] = img);
      }, onError: (_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!QuranRepository.instance.isReady) return const SizedBox.shrink();
    final rows = _rows;
    if (rows.isEmpty) return const SizedBox.shrink();
    final repo = QuranRepository.instance;
    final dark =
        widget.isDark ?? Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        var scale = double.infinity;
        for (final (p, _) in rows) {
          final g = repo.geometryOf(p);
          final s = widget.lineHeight / g.pitch;
          if (s < scale) scale = s;
        }
        var widest = 0.0;
        for (final (_, s) in rows) {
          if (s.right - s.left > widest) widest = s.right - s.left;
        }
        if (constraints.maxWidth.isFinite &&
            widest * scale > constraints.maxWidth) {
          scale = constraints.maxWidth / widest;
        }
        double rowHeight(int p) => repo.geometryOf(p).pitch * scale;
        var height = 0.0;
        for (final (p, _) in rows) {
          height += rowHeight(p);
        }
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : widest * scale;
        final painter = CustomPaint(
          size: Size(width, height),
          painter: _AyahScanPainter(
            rows: rows,
            images: Map.of(_images),
            scale: scale,
          ),
        );
        return Semantics(
          label: '${widget.surah}:${widget.ayah}',
          child: dark
              ? ColorFiltered(
                  colorFilter: const ColorFilter.matrix(scanDarkModeMatrix),
                  child: painter,
                )
              : painter,
        );
      },
    );
  }
}

class _AyahScanPainter extends CustomPainter {
  _AyahScanPainter({
    required this.rows,
    required this.images,
    required this.scale,
  });

  final List<(int, ScanSegment)> rows;
  final Map<int, ui.Image> images;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final repo = QuranRepository.instance;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    var y = 0.0;
    for (final (p, s) in rows) {
      final g = repo.geometryOf(p);
      final src = g.segmentRect(s);
      final h = src.height * scale;
      final w = src.width * scale;
      final img = images[p];
      if (img != null) {
        // Right-aligned: Arabic rows start on the right.
        canvas.drawImageRect(
          img,
          src,
          Rect.fromLTWH(size.width - w, y, w, h),
          paint,
        );
      }
      y += h;
    }
  }

  @override
  bool shouldRepaint(covariant _AyahScanPainter old) =>
      old.scale != scale ||
      old.images.length != images.length ||
      old.rows.length != rows.length;
}

/// Decoded page images for [AyahScanText], a few kept in memory.
abstract final class _ScanImageCache {
  static const int _max = 8;
  static final Map<int, Future<ui.Image>> _cache = {};

  static Future<ui.Image> load(int page) {
    final hit = _cache.remove(page);
    if (hit != null) {
      _cache[page] = hit;
      return hit;
    }
    final completer = Completer<ui.Image>();
    final stream = AssetImage(
      scanPageAsset(page),
      package: 'qcf_quran_plus',
    ).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        // Keep our own handle: the stream may release its image once the
        // last listener is gone.
        completer.complete(info.image.clone());
        info.dispose();
        stream.removeListener(listener);
      },
      onError: (e, st) {
        completer.completeError(e, st);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    final future = completer.future;
    _cache[page] = future;
    while (_cache.length > _max) {
      _cache.remove(_cache.keys.first);
    }
    future.then((_) {}, onError: (Object _) {
      _cache.remove(page);
    });
    return future;
  }
}
