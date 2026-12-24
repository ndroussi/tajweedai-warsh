import 'dart:ui';

/// Where the verses sit on one scanned mushaf page.
///
/// Every page of the Warsh mushaf ships as an image of its text block
/// (`assets/scan/NNN.webp`). Its geometry, measured on the scan, gives the
/// text rows and, for each verse on the page, the horizontal span it covers
/// on each row. Coordinates are image pixels.
class ScanPageGeometry {
  /// Width of the page image in pixels.
  final double width;

  /// Height of the page image in pixels.
  final double height;

  /// Distance between two text rows in pixels.
  final double pitch;

  /// The text rows, top to bottom.
  final List<ScanRow> rows;

  /// The verses (or parts of verses) on the page, in reading order.
  final List<ScanVerse> verses;

  /// Creates a [ScanPageGeometry].
  const ScanPageGeometry({
    required this.width,
    required this.height,
    required this.pitch,
    required this.rows,
    required this.verses,
  });

  /// Decodes one page record of `geometry.json.gz`.
  factory ScanPageGeometry.fromJson(Map<String, dynamic> json) {
    final rows = [
      for (final r in json['rows'] as List)
        ScanRow(
          centerY: (r[0] as num).toDouble(),
          left: (r[1] as num).toDouble(),
          right: (r[2] as num).toDouble(),
        ),
    ];
    return ScanPageGeometry(
      width: (json['w'] as num).toDouble(),
      height: (json['h'] as num).toDouble(),
      pitch: (json['pitch'] as num).toDouble(),
      rows: rows,
      verses: [
        for (final v in json['verses'] as List)
          ScanVerse(
            surah: (v[0] as num).toInt(),
            ayah: (v[1] as num).toInt(),
            segments: [
              for (final s in v[2] as List)
                ScanSegment(
                  row: (s[0] as num).toInt(),
                  left: (s[1] as num).toDouble(),
                  right: (s[2] as num).toDouble(),
                ),
            ],
          ),
      ],
    );
  }

  /// The band a segment occupies on the page image.
  Rect segmentRect(ScanSegment segment) {
    final cy = rows[segment.row - 1].centerY;
    return Rect.fromLTRB(
      segment.left,
      cy - pitch * 0.5,
      segment.right,
      cy + pitch * 0.5,
    );
  }

  /// The segments of (`surah`, `ayah`) on this page; empty when the verse
  /// is not on it.
  List<ScanSegment> segmentsOf(int surah, int ayah) {
    for (final v in verses) {
      if (v.surah == surah && v.ayah == ayah) return v.segments;
    }
    return const [];
  }

  /// The verse under [point] (image pixels), or `null`.
  ScanVerse? verseAt(Offset point) {
    for (final v in verses) {
      for (final s in v.segments) {
        if (segmentRect(s).inflate(4).contains(point)) return v;
      }
    }
    return null;
  }
}

/// One text row of a page image.
class ScanRow {
  /// Vertical centre of the row.
  final double centerY;

  /// Left edge of the ink on the row (-1 when the row is empty).
  final double left;

  /// Right edge of the ink on the row.
  final double right;

  /// Creates a [ScanRow].
  const ScanRow({
    required this.centerY,
    required this.left,
    required this.right,
  });
}

/// A verse, or the part of it printed on one page.
class ScanVerse {
  /// The surah number.
  final int surah;

  /// The verse number, Warsh count.
  final int ayah;

  /// The row spans it covers on the page, in reading order.
  final List<ScanSegment> segments;

  /// Creates a [ScanVerse].
  const ScanVerse({
    required this.surah,
    required this.ayah,
    required this.segments,
  });
}

/// The span a verse covers on one row: from [left] to [right] in image
/// pixels, on the 1-based [row].
class ScanSegment {
  /// The 1-based text row.
  final int row;

  /// Left edge in image pixels.
  final double left;

  /// Right edge in image pixels.
  final double right;

  /// Creates a [ScanSegment].
  const ScanSegment({
    required this.row,
    required this.left,
    required this.right,
  });
}

/// The asset path of a scanned page image, inside this package.
String scanPageAsset(int pageNumber) =>
    'assets/scan/${pageNumber.toString().padLeft(3, '0')}.webp';

/// A colour matrix that turns the dark ink of the scans light, for dark mode,
/// while keeping the tajweed colours recognisable.
const List<double> scanDarkModeMatrix = <double>[
  1 - 0.88 * 0.299, -0.88 * 0.587, -0.88 * 0.114, 0, 0.88 * 255, //
  -0.88 * 0.299, 1 - 0.88 * 0.587, -0.88 * 0.114, 0, 0.88 * 255, //
  -0.88 * 0.299, -0.88 * 0.587, 1 - 0.88 * 0.114, 0, 0.88 * 255, //
  0, 0, 0, 1, 0, //
];
