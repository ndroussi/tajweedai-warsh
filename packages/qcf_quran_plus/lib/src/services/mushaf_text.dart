/// The text and line layout of the Warsh mushaf.
///
/// The layout comes from the King Fahd Glorious Quran Printing Complex
/// (KFGQPC) Warsh edition: its Word document gives every page line by line,
/// and `assets/data/mushaf.json.gz` keeps exactly those lines. Each line is
/// a surah title, a basmala, or verse text cut into pieces, one piece per
/// verse that shows on the line. A piece that ends its verse carries the
/// verse-end mark (`۝` and the number), which the KFGQPC Warsh font draws
/// as the ornate verse number.
library;

/// What a mushaf line holds.
enum MushafLineKind {
  /// A surah title, drawn on the surah banner.
  surahTitle,

  /// The basmala that opens a surah.
  basmala,

  /// Verse text.
  verses,
}

/// The part of one verse that shows on one line.
class MushafPiece {
  /// The surah number.
  final int surah;

  /// The verse number (Warsh count).
  final int ayah;

  /// The text as printed. Ends with the verse-end mark when the verse ends
  /// on this line.
  final String text;

  /// Creates a [MushafPiece].
  const MushafPiece({
    required this.surah,
    required this.ayah,
    required this.text,
  });
}

/// One line of a mushaf page.
class MushafLine {
  /// What the line holds.
  final MushafLineKind kind;

  /// For a title, the surah it introduces; otherwise 0.
  final int surah;

  /// The text of a title or basmala line; empty for verse lines.
  final String text;

  /// Whether the printed line is centered rather than justified (the first
  /// two pages).
  final bool centered;

  /// The verse pieces of a verse line, in reading order.
  final List<MushafPiece> pieces;

  /// Creates a [MushafLine].
  const MushafLine({
    required this.kind,
    this.surah = 0,
    this.text = '',
    this.centered = false,
    this.pieces = const [],
  });

  /// Decodes one line record of `mushaf.json.gz`.
  factory MushafLine.fromJson(Map<String, dynamic> json) {
    switch (json['t']) {
      case 'h':
        return MushafLine(
          kind: MushafLineKind.surahTitle,
          surah: (json['s'] as num).toInt(),
          text: json['x'] as String,
        );
      case 'b':
        return MushafLine(
          kind: MushafLineKind.basmala,
          text: json['x'] as String,
        );
      default:
        return MushafLine(
          kind: MushafLineKind.verses,
          centered: json['c'] == 1,
          pieces: [
            for (final p in json['p'] as List)
              MushafPiece(
                surah: (p[0] as num).toInt(),
                ayah: (p[1] as num).toInt(),
                text: p[2] as String,
              ),
          ],
        );
    }
  }

  /// The whole text of the line, pieces joined by spaces.
  String get fullText => kind == MushafLineKind.verses
      ? pieces.map((p) => p.text).join(' ')
      : text;
}

/// The lines of one mushaf page, top to bottom.
class MushafPageText {
  /// The 1-based page number.
  final int pageNumber;

  /// The page's lines (15, or 8 on the first two pages).
  final List<MushafLine> lines;

  /// Creates a [MushafPageText].
  const MushafPageText({required this.pageNumber, required this.lines});

  /// The number of line slots on a full page.
  static const int linesPerPage = 15;

  /// Whether (`surah`, `ayah`) shows on this page.
  bool hasVerse(int surah, int ayah) => lines.any(
        (l) => l.pieces.any((p) => p.surah == surah && p.ayah == ayah),
      );
}

/// The encodings of the KFGQPC Warsh text. Both give the same pages and
/// lines; they differ in the characters used for some marks, and each is
/// drawn by its own font.
enum MushafTextEdition {
  /// The text of KFGQPC Warsh 3.0 (`mushaf.json.gz`). A verse ends with
  /// `۝` and its number.
  v3('assets/data/mushaf.json.gz'),

  /// The text of KFGQPC Warsh 2.1 (`mushaf_v21.json.gz`). A verse ends with
  /// its number alone, which the 2.1 font draws as the ornament.
  v21('assets/data/mushaf_v21.json.gz');

  const MushafTextEdition(this.asset);

  /// The bundled asset holding the edition's pages.
  final String asset;

  /// The verse-end mark of verse [ayah] in this edition.
  String verseEndMark(int ayah) => switch (this) {
        MushafTextEdition.v3 => '۝${arabicDigits(ayah)}',
        MushafTextEdition.v21 => arabicDigits(ayah),
      };

  /// [text] without a verse-end mark at its end.
  String stripVerseEnd(String text) => switch (this) {
        MushafTextEdition.v3 => text.replaceFirst(RegExp(r'\s*۝[٠-٩]+$'), ''),
        MushafTextEdition.v21 => text.replaceFirst(RegExp(r'\s*[٠-٩]+$'), ''),
      };
}

/// A typeface the mushaf can be drawn in.
enum MushafFont {
  /// KFGQPC Warsh 3.0, the King Fahd Complex's current Warsh font.
  kfgqpcV3(
    id: 'kfgqpc_v3',
    family: 'KFGQPCWarsh',
    edition: MushafTextEdition.v3,
    referenceLineEms: 20.0,
  ),

  /// AALMAGHRIBI, a Moroccan (Maghribi) script. It draws the 2.1 text,
  /// whose letters it covers; it lacks some Quranic marks, and letters that
  /// carry them are drawn by the KFGQPC Warsh 2.1 font, which is bundled
  /// for that alone.
  maghribi(
    id: 'aalmaghribi',
    family: 'AALMAGHRIBI',
    edition: MushafTextEdition.v21,
    referenceLineEms: 21.0,
    fallback: ['KFGQPCWarshV21'],
    verseNumberFamily: 'KFGQPCWarshV21',
  );

  const MushafFont({
    required this.id,
    required this.family,
    required this.edition,
    required this.referenceLineEms,
    this.fallback = const [],
    this.verseNumberFamily,
  });

  /// A stable id for saving the choice.
  final String id;

  /// The font family, bundled with this package.
  final String family;

  /// The text encoding this font draws.
  final MushafTextEdition edition;

  /// The width of a typical full line, in ems of this font.
  final double referenceLineEms;

  /// Families that draw what this font cannot.
  final List<String> fallback;

  /// The family that draws the verse numbers, when not this font: the
  /// Maghribi font's own numbers are plain digits in a box, so the 2.1
  /// font draws them as the round ornament.
  final String? verseNumberFamily;

  /// The font with [id], or the default when there is none.
  static MushafFont byId(String? id) => MushafFont.values.firstWhere(
        (f) => f.id == id,
        orElse: () => MushafFont.kfgqpcV3,
      );
}

/// The font family of the KFGQPC Warsh 3.0 typeface, bundled with this
/// package.
const String warshFontFamily = 'KFGQPCWarsh';

/// The Western digits of [n] as Arabic-Indic digits.
String arabicDigits(int n) {
  const digits = '٠١٢٣٤٥٦٧٨٩';
  return n
      .toString()
      .split('')
      .map((d) => digits[d.codeUnitAt(0) - 48])
      .join();
}

/// The verse-end mark of verse [ayah] in the KFGQPC Warsh 3.0 text, drawn
/// by its font as the ornate verse number.
String verseEndMark(int ayah) => MushafTextEdition.v3.verseEndMark(ayah);
