/// Tajweed colouring for the Warsh text (Al-Azraq route), with the eight
/// colours of the coloured Warsh mushaf's key:
///
/// | colour | key |
/// |---|---|
/// | maroon | مدّ 6 حركات لزوماً |
/// | orange | مدّ 2 أو 4 أو 6 جوازاً |
/// | crimson | مدّ مشبع 6 حركات |
/// | brown | مدّ حركتان |
/// | green | إخفاء، ومواقع الغُنّة (حركتان) |
/// | grey | إدغام، وما لا يُلفظ |
/// | teal | تفخيم |
/// | blue | قلقلة |
///
/// The rules read the KFGQPC Warsh 3.0 spelling, where the marks already
/// carry most of the reading: a maddah on every lengthened letter, a bare
/// noon for ikhfa, an open tanween before ikhfa and idgham, the small meem
/// for iqlab, a shadda on the letter a noon merges into, and a sukun on an
/// alef or waw that is not read. The 2.1 spelling used by the Maghribi font
/// takes its colours from the 3.0 text word by word ([transfer]).
library;

/// One colour of the Warsh tajweed key.
enum WarshTajweed {
  /// Necessary madd, six counts: a maddah before a sukun or shadda, and the
  /// opening letters of a surah.
  maddLazim('مدّ ٦ حركات لزوماً', 'Necessary madd, 6 counts'),

  /// Permissible madd, two, four or six counts: madd badal, madd leen before
  /// a hamza, and a madd before a stop.
  maddJaiz('مدّ ٢ أو ٤ أو ٦ جوازاً', 'Permissible madd, 2, 4 or 6 counts'),

  /// Saturated madd, six counts: the joined and the separated madd, which
  /// Warsh lengthens alike.
  maddMushba('مدّ مشبع ٦ حركات', 'Saturated madd, 6 counts'),

  /// Madd of two counts: the short connecting madd (the small waw and yeh).
  maddHarakatan('مدّ حركتان', 'Madd, 2 counts'),

  /// Ikhfa and the places of ghunnah, two counts.
  ghunna('إخفاء، ومواقع الغُنّة (حركتان)', 'Ikhfa and ghunnah, 2 counts'),

  /// Idgham, and letters that are not pronounced.
  idgham('إدغام، وما لا يُلفظ', 'Idgham and silent letters'),

  /// Heavy letters: the raised letters, a heavy ra and a heavy lam.
  tafkhim('تفخيم', 'Tafkhim'),

  /// Qalqalah.
  qalqala('قلقلة', 'Qalqalah');

  const WarshTajweed(this.label, this.englishName);

  /// The Arabic label, as the printed key words it.
  final String label;

  /// The English name.
  final String englishName;
}

/// Finds the [WarshTajweed] colour of every character of a verse.
abstract final class WarshTajweedAnnotator {
  // marks
  static const int _fathatan = 0x064B;
  static const int _dammatan = 0x064C;
  static const int _kasratan = 0x064D;
  static const int _fatha = 0x064E;
  static const int _damma = 0x064F;
  static const int _kasra = 0x0650;
  static const int _shadda = 0x0651;
  static const int _sukun = 0x0652;
  static const int _maddah = 0x0653;
  static const int _hamzaAbove = 0x0654;
  static const int _hamzaBelow = 0x0655;
  static const int _imalaDot = 0x065C;
  static const int _daggerAlef = 0x0670;
  static const int _iqlab = 0x06E2;
  static const int _smallWaw = 0x06E5;
  static const int _smallYeh = 0x06E6;
  static const int _smallFarsiYeh = 0x08C9;
  static const int _stop = 0x08CC;
  static const int _openFathatan = 0x08F0;
  static const int _openDammatan = 0x08F1;
  static const int _openKasratan = 0x08F2;

  // letters
  static const int _alef = 0x0627;
  static const int _alefMaqsura = 0x0649;
  static const int _waw = 0x0648;
  static const int _yeh = 0x064A;
  static const int _yehBarree = 0x06D2;
  static const int _yehThreeDots = 0x06D1;
  static const int _tatweel = 0x0640;
  static const int _noon = 0x0646;
  static const int _meem = 0x0645;
  static const int _ra = 0x0631;
  static const int _lam = 0x0644;
  static const int _ba = 0x0628;

  static const String _ikhfaLetters = 'صذثكجشقسدطزفتضظ';
  static const String _qalqalaLetters = 'قطبجد';
  static const String _istilaLetters = 'خصضغطقظ';
  static const String _hamzaLetters = 'ءأإؤئ';

  /// A combining mark (vowel, sign or small letter).
  static bool isMark(int c) =>
      (c >= 0x064B && c <= 0x065F) ||
      c == _daggerAlef ||
      (c >= 0x06D6 &&
          c <= 0x06ED &&
          c != 0x06DD &&
          c != 0x06DE &&
          c != 0x06E9) ||
      (c >= 0x08C9 && c <= 0x08FF) ||
      c == 0x0887 ||
      c == 0x0888;

  static bool _isSpace(int c) => c == 0x20 || c == 0xA0 || c == 0x0A;

  /// A letter: anything that is not a mark, a space, a digit or a verse sign.
  static bool isLetter(int c) =>
      !isMark(c) &&
      !_isSpace(c) &&
      !(c >= 0x0660 && c <= 0x0669) &&
      c != 0x06DD &&
      c != 0x06DE &&
      c != 0x06E9;

  /// The colour of each UTF-16 unit of [text], a whole verse in the 3.0
  /// spelling (with or without its verse-end mark). A verse is read as
  /// ending in a stop.
  static List<WarshTajweed?> annotate(String text) => _Verse(text).annotate();

  /// Carries the colours of [source] (3.0 spelling, coloured by
  /// [annotate]) over to [target], the same text in the 2.1 spelling, word
  /// by word and letter by letter. A word whose letters don't pair up stays
  /// plain.
  static List<WarshTajweed?> transfer(
    String source,
    List<WarshTajweed?> colours,
    String target,
  ) {
    final out = List<WarshTajweed?>.filled(target.length, null);
    final sw = _words(source), tw = _words(target);
    if (sw.length != tw.length) return out;
    for (var w = 0; w < sw.length; w++) {
      final a = _clusters(source, sw[w].$1, sw[w].$2, v21: false);
      final b = _clusters(target, tw[w].$1, tw[w].$2, v21: true);
      if (a.length != b.length) continue;
      for (var k = 0; k < a.length; k++) {
        final base = colours[a[k].$1];
        // marks coloured apart from their letter (tanween, small waw/yeh)
        final markColours = <int, WarshTajweed?>{};
        for (var i = a[k].$1 + 1; i < a[k].$2; i++) {
          final cls = _markClass(source.codeUnitAt(i));
          if (cls != null) markColours[cls] = colours[i];
        }
        for (var i = b[k].$1; i < b[k].$2; i++) {
          final cls = i == b[k].$1 ? null : _markClass(target.codeUnitAt(i));
          out[i] = cls != null && markColours.containsKey(cls)
              ? markColours[cls]
              : base;
        }
      }
    }
    return out;
  }

  /// The two spellings' marks that may be coloured apart from their letter,
  /// by kind.
  static int? _markClass(int c) => switch (c) {
        _openFathatan || 0x0657 || _fathatan => 1,
        _openDammatan || 0x065E || _dammatan => 2,
        _openKasratan || 0x0656 || _kasratan => 3,
        _smallWaw => 4,
        _smallYeh || _smallFarsiYeh => 5,
        _daggerAlef => 6,
        _maddah => 7,
        _ => null,
      };

  /// The words of [text] as (start, end) ranges.
  static List<(int, int)> _words(String text) {
    final out = <(int, int)>[];
    var start = -1;
    for (var i = 0; i <= text.length; i++) {
      final space = i == text.length || _isSpace(text.codeUnitAt(i));
      if (space) {
        if (start >= 0) out.add((start, i));
        start = -1;
      } else if (start < 0) {
        start = i;
      }
    }
    return out;
  }

  /// The letters of a word as (start, end) ranges: the letter, its marks,
  /// and any tatweel after it with that tatweel's marks.
  static List<(int, int)> _clusters(
    String text,
    int start,
    int end, {
    required bool v21,
  }) {
    final out = <(int, int)>[];
    bool letter(int c) =>
        c != _tatweel && (isLetter(c) || (v21 && (c == 0x06E7 || c == 0x06E8)));
    for (var i = start; i < end; i++) {
      final c = text.codeUnitAt(i);
      if (letter(c)) {
        out.add((i, i + 1));
      } else if (out.isNotEmpty) {
        out[out.length - 1] = (out.last.$1, i + 1);
      }
    }
    return out;
  }
}

typedef _W = WarshTajweedAnnotator;

class _Verse {
  _Verse(this.t) : rules = List<WarshTajweed?>.filled(t.length, null);

  final String t;
  final List<WarshTajweed?> rules;

  int at(int i) => t.codeUnitAt(i);
  String ch(int i) => t[i];

  bool isLetter(int i) => WarshTajweedAnnotator.isLetter(at(i));

  /// The marks right after the letter at [i] (and after a tatweel that
  /// follows it, which only carries marks).
  List<int> marks(int i) {
    final out = <int>[];
    for (var j = i + 1; j < t.length; j++) {
      final c = at(j);
      if (WarshTajweedAnnotator.isMark(c)) {
        out.add(c);
      } else {
        break;
      }
    }
    return out;
  }

  /// One past the last mark of the letter at [i].
  int clusterEnd(int i) {
    var j = i + 1;
    while (j < t.length && WarshTajweedAnnotator.isMark(at(j))) {
      j++;
    }
    return j;
  }

  /// The next letter after [i], skipping marks, spaces and verse signs; -1
  /// at the end. Tatweels are skipped unless they carry a hamza.
  int next(int i) {
    for (var j = i + 1; j < t.length; j++) {
      if (!isLetter(j)) continue;
      if (at(j) == _W._tatweel && !hasHamzaMark(j)) continue;
      return j;
    }
    return -1;
  }

  /// The letter before [i]; -1 at the start.
  int prev(int i) {
    for (var j = i - 1; j >= 0; j--) {
      if (!isLetter(j)) continue;
      if (at(j) == _W._tatweel && !hasHamzaMark(j)) continue;
      return j;
    }
    return -1;
  }

  /// Whether a space or verse sign lies between [i] and [j].
  bool crosses(int i, int j) {
    final a = i < j ? i : j, b = i < j ? j : i;
    for (var k = a + 1; k < b; k++) {
      final c = at(k);
      if (c == 0x20 || c == 0xA0 || c == 0x06DD || c == 0x06DE) return true;
    }
    return false;
  }

  bool hasHamzaMark(int i) {
    final m = marks(i);
    return m.contains(_W._hamzaAbove) || m.contains(_W._hamzaBelow);
  }

  bool has(int i, int mark) => marks(i).contains(mark);
  bool bare(int i) => marks(i).every((c) => c == _W._stop);
  bool sukun(int i) => has(i, _W._sukun);
  bool shadda(int i) => has(i, _W._shadda);

  bool openTanween(int i) {
    final m = marks(i);
    return m.contains(_W._openFathatan) ||
        m.contains(_W._openDammatan) ||
        m.contains(_W._openKasratan);
  }

  bool kasra(int i) {
    final m = marks(i);
    return m.contains(_W._kasra) ||
        m.contains(_W._kasratan) ||
        m.contains(_W._openKasratan);
  }

  bool damma(int i) {
    final m = marks(i);
    return m.contains(_W._damma) ||
        m.contains(_W._dammatan) ||
        m.contains(_W._openDammatan);
  }

  /// A fatha on the letter, or on the alef after it that seats a fathatan.
  bool fatha(int i) {
    final m = marks(i);
    if (m.contains(_W._fatha) ||
        m.contains(_W._fathatan) ||
        m.contains(_W._openFathatan)) {
      return true;
    }
    final k = next(i);
    return m.isEmpty &&
        k > 0 &&
        !crosses(i, k) &&
        (at(k) == _W._alef || at(k) == _W._alefMaqsura) &&
        (has(k, _W._fathatan) || has(k, _W._openFathatan));
  }

  bool isYeh(int i) =>
      at(i) == _W._yeh || at(i) == _W._yehBarree || at(i) == _W._yehThreeDots;

  /// A hamza: a hamza letter, a seat carrying a hamza mark, or one of the
  /// alefs the 3.0 font draws with the round hamza dot.
  bool isHamza(int i) {
    if (_W._hamzaLetters.contains(ch(i))) return true;
    final c = at(i);
    if (c == 0x0876 || c == 0x0879) return true;
    return hasHamzaMark(i);
  }

  /// An alef of the 3.0 font that carries no hamza: the connecting alef
  /// with its vowel sign.
  bool isWasla(int i) {
    final c = at(i);
    return c == 0x0671 ||
        (c >= 0x0870 && c <= 0x0879 && c != 0x0876 && c != 0x0879) ||
        (c == _W._alef && has(i, 0x06EC));
  }

  /// The lam of the article «ال»: right after the connecting alef that
  /// opens its word (behind any one-letter prefixes).
  bool isArticleLam(int i) {
    final p = prev(i);
    if (p < 0 || crosses(p, i)) return false;
    final c = at(p);
    // «لِلنَّاسِ»: after the preposition lam the article drops its alef
    final pp = prev(p);
    if (c == _W._lam && kasra(p) && (pp < 0 || crosses(pp, p))) return true;
    final plainAlef = c == _W._alef && !has(p, _W._daggerAlef);
    if (!plainAlef && !isWasla(p)) return false;
    final q = prev(p);
    if (q < 0 || crosses(q, p)) return true;
    // «بِال», «وَال», «فَال», «كَال», «لِل» written with its alef
    final r = prev(q);
    return 'بوفكل'.contains(ch(q)) &&
        (r < 0 || crosses(r, q) || 'وف'.contains(ch(r)));
  }

  /// A letter of prolongation read as one: a bare alef or alef maqsura after
  /// a fatha, a bare waw after a damma, a bare yeh after a kasra.
  bool isMaddLetter(int i) {
    final c = at(i);
    final m = marks(i)
        .where((x) => x != _W._maddah && x != _W._imalaDot && x != _W._stop);
    final p = prev(i);
    if (p < 0 || crosses(p, i)) return false;
    if (c == _W._alef && m.isEmpty) return fatha(p) || isHamza(p);
    if (c == _W._alefMaqsura &&
        m.every((x) => x == _W._daggerAlef || x == _W._stop)) {
      return fatha(p) || isHamza(p);
    }
    if (c == _W._waw && m.isEmpty) return damma(p);
    if (isYeh(i) && m.isEmpty) return kasra(p);
    return false;
  }

  /// A madd letter, or a letter carrying a dagger alef or small waw/yeh.
  bool carriesMadd(int i) {
    if (isMaddLetter(i)) return true;
    final m = marks(i);
    return m.contains(_W._daggerAlef) ||
        m.contains(_W._smallWaw) ||
        m.contains(_W._smallYeh) ||
        m.contains(_W._smallFarsiYeh);
  }

  /// A waw or yeh with a sukun after a fatha.
  bool isLeen(int i) {
    if (at(i) != _W._waw && !isYeh(i)) return false;
    if (!sukun(i)) return false;
    final p = prev(i);
    return p >= 0 && !crosses(p, i) && fatha(p);
  }

  /// Colours the letter at [i] and its marks, unless already coloured.
  void mark(int i, WarshTajweed rule) {
    if (i < 0 || i >= t.length || rules[i] != null) return;
    final end = clusterEnd(i);
    for (var k = i; k < end; k++) {
      rules[k] ??= rule;
    }
  }

  /// Colours the madd at [i]: the whole letter when it is a letter of
  /// prolongation, only the dagger alef, small waw or small yeh (and the
  /// maddah) when a consonant carries the madd.
  void markMadd(int i, WarshTajweed rule) {
    if (isMaddLetter(i) || isLeen(i)) {
      mark(i, rule);
    } else {
      markMarks(i, _maddMarks, rule);
    }
  }

  static const _maddMarks = {0x0670, 0x06E5, 0x06E6, 0x08C9, 0x0653};

  /// Colours the marks [which] of the letter at [i] only.
  void markMarks(int i, Set<int> which, WarshTajweed rule) {
    final end = clusterEnd(i);
    for (var k = i + 1; k < end; k++) {
      if (which.contains(at(k))) rules[k] ??= rule;
    }
  }

  static const _tanweens = {
    0x08F0, 0x08F1, 0x08F2, 0x064B, 0x064C, 0x064D, //
  };
  static const _silas = {0x06E5, 0x06E6, 0x08C9};

  /// Where the reader stops: letters carrying the stop sign, and the last
  /// letter of the verse.
  Set<int> stops() {
    final out = <int>{};
    for (var i = 0; i < t.length; i++) {
      if (at(i) == _W._stop) {
        final p = prev(i + 1);
        if (p >= 0) out.add(p);
      }
    }
    final last = prev(t.length);
    if (last >= 0) out.add(last);
    return out;
  }

  List<WarshTajweed?> annotate() {
    if (t.isEmpty) return rules;
    final stopAt = stops();

    // 1) what is not read: an alef with a sukun, and a waw or yeh with a
    //    sukun after the vowel of its own kind
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || !sukun(i)) continue;
      final c = at(i);
      if (c == _W._alef) {
        mark(i, WarshTajweed.idgham);
        continue;
      }
      final p = prev(i);
      if (p < 0 || crosses(p, i)) continue;
      if (c == _W._waw && (damma(p) || at(p) == 0x0873 || at(p) == 0x0872)) {
        mark(i, WarshTajweed.idgham);
      } else if (isYeh(i) && kasra(p)) {
        mark(i, WarshTajweed.idgham);
      }
    }

    // 2) the madds drawn with a maddah
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || rules[i] != null || !has(i, _W._maddah)) continue;
      final m = marks(i);
      final sila = m.contains(_W._smallWaw) ||
          m.contains(_W._smallYeh) ||
          m.contains(_W._smallFarsiYeh);
      if (!sila && !carriesMadd(i)) {
        // a maddah on a consonant: the opening letters of a surah
        mark(i, WarshTajweed.maddLazim);
        continue;
      }
      final k = next(i);
      final lazim = k > 0 &&
          !crosses(i, k) &&
          !isHamza(k) &&
          (shadda(k) || sukun(k) || (bare(k) && !isMaddLetter(k)));
      markMadd(i, lazim ? WarshTajweed.maddLazim : WarshTajweed.maddMushba);
    }

    // 3) the short connecting madd: a small waw or yeh without a maddah
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i)) continue;
      final m = marks(i);
      if (m.contains(_W._maddah)) continue;
      if (m.any(_silas.contains)) {
        markMarks(i, _silas, WarshTajweed.maddHarakatan);
      }
    }

    // 4) noon, tanween and meem; ghunnah; qalqalah
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || rules[i] != null) continue;
      final c = at(i);
      final m = marks(i);

      if (m.contains(_W._iqlab)) {
        mark(i, WarshTajweed.ghunna);
        continue;
      }
      if ((c == _W._noon || c == _W._meem) && m.contains(_W._shadda)) {
        mark(i, WarshTajweed.ghunna);
        continue;
      }

      final tanween = openTanween(i);
      final noon = c == _W._noon &&
          (m.isEmpty || (m.length == 1 && m.first == _W._sukun));
      if (tanween || noon) {
        final k = next(i);
        if (k > 0) {
          final f = ch(k);
          final across = crosses(i, k);
          WarshTajweed? self;
          var follower = false;
          if (across && 'يو'.contains(f)) {
            self = WarshTajweed.idgham;
            follower = true;
          } else if (across && 'نم'.contains(f) && shadda(k)) {
            self = WarshTajweed.idgham;
          } else if (across && 'لر'.contains(f) && shadda(k)) {
            self = WarshTajweed.idgham;
          } else if (_W._ikhfaLetters.contains(f) && (tanween || bare(i))) {
            self = WarshTajweed.ghunna;
          }
          if (self != null) {
            if (tanween) {
              markMarks(i, _tanweens, self);
            } else {
              mark(i, self);
            }
            if (follower) mark(k, WarshTajweed.ghunna);
            continue;
          }
        }
      }

      if (c == _W._meem && m.isEmpty) {
        final k = next(i);
        if (k > 0 && at(k) == _W._ba) {
          mark(i, WarshTajweed.ghunna);
          continue;
        }
        // before a doubled meem the first meem stays plain, as printed;
        // the doubled one is coloured as a ghunnah
        if (k > 0 && at(k) == _W._meem && shadda(k)) continue;
      }

      if (_W._qalqalaLetters.contains(ch(i)) && m.contains(_W._sukun)) {
        mark(i, WarshTajweed.qalqala);
        continue;
      }
    }

    // 5) other idgham: a bare letter before a doubled one, as in the
    //    article «ال» before a sun letter and «قَد تَّبَيَّنَ»
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || rules[i] != null || !bare(i)) continue;
      final c = at(i);
      if (c == _W._alef || c == _W._alefMaqsura || isWasla(i)) continue;
      if (c == _W._tatweel || isMaddLetter(i)) continue;
      // the article's lam before a sun letter is printed plain
      if (c == _W._lam && isArticleLam(i)) continue;
      final k = next(i);
      if (k > 0 && shadda(k)) mark(i, WarshTajweed.idgham);
    }

    // 6) permissible madd: badal, leen before a hamza, a madd before a stop
    final word = _wordSkeleton;
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || !isHamza(i)) continue;
      final k = next(i);
      if (k < 0 || crosses(i, k) || rules[k] != null) continue;
      if (!isMaddLetter(k)) continue;
      // a hamza after a resting letter in its word is not lengthened
      final p = prev(i);
      if (p >= 0 && !crosses(p, i) && sukun(p)) continue;
      final w = word(i);
      if (w.contains('اسرءيل') || w.contains('اسرايل') || w.contains('يواخذ')) {
        continue;
      }
      mark(k, WarshTajweed.maddJaiz);
    }
    // badal after a hamza dropped by naql: «ٱلَاخِرَة», «ٱلُاولَىٰ», «مَنَ اٰمَنَ»
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i)) continue;
      final c = at(i);
      if (c == _W._alef && has(i, _W._daggerAlef) && rules[i] == null) {
        final p = prev(i);
        if (p >= 0 && crosses(p, i)) mark(i, WarshTajweed.maddJaiz);
        continue;
      }
      if (c != _W._lam || !isArticleLam(i) || sukun(i) || bare(i)) continue;
      final a = next(i);
      if (a < 0 || crosses(i, a) || at(a) != _W._alef || !bare(a)) continue;
      final x = next(a);
      if (x < 0 || crosses(a, x)) continue;
      if (fatha(i)) {
        if (!sukun(x) && !bare(x) && !shadda(x)) mark(a, WarshTajweed.maddJaiz);
      } else if ((damma(i) && at(x) == _W._waw && bare(x)) ||
          (kasra(i) && isYeh(x) && bare(x))) {
        mark(x, WarshTajweed.maddJaiz);
      }
    }
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || rules[i] != null || !isLeen(i)) continue;
      final k = next(i);
      if (k > 0 && !crosses(i, k) && isHamza(k)) {
        mark(i, WarshTajweed.maddJaiz);
      }
    }
    for (final last in stopAt) {
      final p = prev(last);
      if (p < 0 || crosses(p, last)) continue;
      if (rules[p] == null && (carriesMadd(p) || isLeen(p))) {
        markMadd(p, WarshTajweed.maddJaiz);
      }
      // qalqalah where the reader stops
      if (rules[last] == null && _W._qalqalaLetters.contains(ch(last))) {
        mark(last, WarshTajweed.qalqala);
      }
    }

    // 7) tafkhim: the raised letters, a heavy ra, a heavy lam
    for (var i = 0; i < t.length; i++) {
      if (!isLetter(i) || rules[i] != null) continue;
      final c = at(i);
      if (_W._istilaLetters.contains(ch(i))) {
        mark(i, WarshTajweed.tafkhim);
      } else if (c == _W._ra) {
        if (!_raIsLight(i, stopAt.contains(i))) mark(i, WarshTajweed.tafkhim);
      } else if (c == _W._lam && _lamIsHeavy(i)) {
        mark(i, WarshTajweed.tafkhim);
      }
    }
    return rules;
  }

  /// The letters of the word around [i], without marks, with the hamza
  /// seats folded to a plain hamza and alef.
  String _wordSkeleton(int i) {
    var s = i, e = i;
    while (s > 0 && !_isBreak(at(s - 1))) {
      s--;
    }
    while (e < t.length && !_isBreak(at(e))) {
      e++;
    }
    final b = StringBuffer();
    for (var k = s; k < e; k++) {
      final c = at(k);
      if (WarshTajweedAnnotator.isMark(c) || c == _W._tatweel) continue;
      if (c >= 0x0870 && c <= 0x0879) {
        b.write('ا');
      } else if ('أإآ'.contains(t[k])) {
        b.write('ا');
      } else if ('ؤئ'.contains(t[k])) {
        b.write('ء');
      } else if (c == _W._yehBarree || c == _W._yehThreeDots) {
        b.write('ي');
      } else {
        b.write(t[k]);
      }
    }
    return b.toString();
  }

  static bool _isBreak(int c) =>
      c == 0x20 || c == 0xA0 || c == 0x06DD || c == 0x06DE;

  /// Whether the ra at [i] is light (tarqiq) in Warsh's reading.
  bool _raIsLight(int i, bool atStop) {
    final m = marks(i);
    if (kasra(i) || m.contains(_W._imalaDot)) return true;
    // a light ra is not followed in its word by a raised letter (alone or
    // after an alef), nor by another ra
    final n1 = next(i);
    if (n1 > 0 && !crosses(i, n1)) {
      final f = ch(n1);
      if (_W._istilaLetters.contains(f) || at(n1) == _W._ra) return false;
      if (at(n1) == _W._alef) {
        final n2 = next(n1);
        if (n2 > 0 && !crosses(n1, n2)) {
          if (_W._istilaLetters.contains(ch(n2)) || at(n2) == _W._ra) {
            return false;
          }
        }
      }
      if (has(n1, _W._imalaDot)) return true;
    }
    final p = prev(i);
    if (p < 0 || crosses(p, i)) return false;
    bool wordInitialPrefix(int j) {
      final q = prev(j);
      return (q < 0 || crosses(q, j)) && (at(j) == _W._ba || at(j) == _W._lam);
    }

    // after a kasra in its word (not the kasra of a one-letter prefix)
    if (kasra(p) && !isWasla(p)) return !wordInitialPrefix(p);
    // after a yeh at rest: a yeh of prolongation or of leen
    if (isYeh(p) && (isMaddLetter(p) || isLeen(p) || sukun(p))) return true;
    // after a resting letter that follows a kasra
    if (sukun(p)) {
      final q = prev(p);
      if (q >= 0 && !crosses(q, p) && kasra(q) && !isWasla(q)) {
        // a raised letter between them keeps the ra heavy, except kha
        if (_W._istilaLetters.contains(ch(p)) && ch(p) != 'خ') return false;
        return !wordInitialPrefix(q);
      }
    }
    return false;
  }

  /// Whether the lam at [i] is heavy (taghliz): a lam with a fatha after a
  /// sad, tah or zah that has a fatha or a sukun.
  bool _lamIsHeavy(int i) {
    final m = marks(i);
    if (!m.contains(_W._fatha)) return false;
    final p = prev(i);
    if (p < 0 || crosses(p, i)) return false;
    if (!'صطظ'.contains(ch(p))) return false;
    final pm = marks(p);
    return pm.contains(_W._fatha) || pm.contains(_W._sukun);
  }
}
