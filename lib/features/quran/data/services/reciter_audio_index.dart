import 'dart:convert';

import 'package:flutter/services.dart';

/// Where each verse sits in a reciter's full-surah recordings, in bytes.
///
/// Reciters whose audio comes as one MP3 per surah are played verse by
/// verse: the player fetches a verse's bytes (an HTTP range, or a slice of
/// the downloaded surah file) and plays them as a small MP3 of their own,
/// the same way as reciters recorded one file per verse. No seeking inside
/// the surah file is involved, so it is exact for variable-bitrate files too.
///
/// The table is bundled in `assets/audio/warsh_verse_ranges.json`, keyed by
/// reciter id and surah: the byte where verse 1 starts, then the length of
/// each verse in bytes. It was built from the verse times published by
/// mp3quran.net (in Warsh numbering, the same as the mushaf), mapped to the
/// MP3 frames of each file.
class ReciterAudioIndex {
  ReciterAudioIndex._();

  static final ReciterAudioIndex instance = ReciterAudioIndex._();

  static const String assetPath = 'assets/audio/warsh_verse_ranges.json';

  /// Per reciter and surah: `starts[a - 1]` is the byte where verse `a`
  /// begins, and the last entry is where the last verse ends.
  Map<String, Map<int, List<int>>>? _table;
  Future<void>? _loading;

  bool get isLoaded => _table != null;

  Future<void> ensureLoaded() {
    if (_table != null) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final table = <String, Map<int, List<int>>>{};
      decoded.forEach((reciterId, surahs) {
        final perSurah = <int, List<int>>{};
        (surahs as Map<String, dynamic>).forEach((surah, deltas) {
          var b = 0;
          perSurah[int.parse(surah)] = [
            for (final d in deltas as List<dynamic>) b += (d as num).toInt(),
          ];
        });
        table[reciterId] = perSurah;
      });
      _table = table;
    } finally {
      _loading = null;
    }
  }

  /// Whether [surah] can be played for [reciterId]. `true` while the table
  /// is not loaded yet, so callers do not hide audio before it is.
  bool hasSurah(String reciterId, int surah) {
    final table = _table;
    if (table == null) return true;
    return table[reciterId]?.containsKey(surah) ?? false;
  }

  /// The bytes of the surah file that hold verse [ayah], from its first
  /// byte to the first byte of the next verse (end exclusive), or `null`
  /// when unknown.
  ({int start, int end})? rangeOf(String reciterId, int surah, int ayah) {
    final starts = _table?[reciterId]?[surah];
    if (starts == null || ayah < 1 || ayah >= starts.length) return null;
    return (start: starts[ayah - 1], end: starts[ayah]);
  }
}
