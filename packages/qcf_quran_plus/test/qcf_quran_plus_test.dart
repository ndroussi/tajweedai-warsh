import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

/// Reads a bundled data asset straight from disk (the asset bundle is
/// unavailable in unit tests).
Future<Uint8List> diskAssetReader(String path) {
  return File(path).readAsBytes();
}

void main() {
  setUpAll(() async {
    QuranRepository.instance.debugAssetReader = diskAssetReader;
    await QuranRepository.instance.ensureLoaded();
  });

  group('dataset', () {
    test('has the full Quran', () {
      expect(quran.length, totalVerseCount);
      expect(pageData.length, totalPagesCount);
      expect(surah.length, totalSurahCount);
      expect(juz.length, totalJuzCount);
      expect(quarters.length, 240);
    });
  });

  group('atlas (quran-engine index)', () {
    test('answers cross-page lookups from the index', () {
      final atlas = QuranRepository.instance.atlas;
      expect(atlas.pageOf(2, 255), 42);
      expect(atlas.pageOf(1, 1), 1);
      expect(atlas.pageOf(114, 6), 604);
      expect(atlas.pageRangeOfSurah(2), (2, 49));
      expect(atlas.surahByName('الفاتحة'), 1);
      expect(atlas.surahByName('al fatiha'), 1);
      expect(atlas.surahByName('The Opening'), 1);
      expect(atlas.surahByName('نارنمكو'), isNull);
      expect(atlas.juzOf(2, 255), 3);
      expect(atlas.quarterOf(2, 26), 2);
    });

    test('pageOf rejects unknown verses', () {
      final atlas = QuranRepository.instance.atlas;
      expect(() => atlas.pageOf(2, 999), throwsArgumentError);
    });
  });

  group('metadata helpers', () {
    test('surah names', () {
      expect(getSurahNameArabic(1), 'الفاتحة');
      expect(getSurahName(1), 'Al Fatiha');
      expect(getSurahNameEnglish(1), 'The Opening');
      expect(getPlaceOfRevelation(2), 'Madinah');
      // Warsh: 285 verses (Hafs 2:1 is not counted, Hafs 2:200-201 is
      // one verse and Hafs 2:255 is two).
      expect(getVerseCount(2), 285);
      expect(getVerseCount(1), 7);
      expect(getVerseCount(4), 175);
    });

    test('page lookups', () {
      expect(getPageNumber(2, 255), 42);
      expect(getPageNumber(1, 1), 1);
      expect(getPageNumber(114, 6), 604);
      expect(getVerseCountByPage(1), 7);
      expect(getSurahCountByPage(2), 1);
      expect(getPageData(42), isNotEmpty);
    });

    test('juz and quarters', () {
      expect(getJuzNumber(2, 255), 3);
      expect(getJuzNumber(1, 1), 1);
      expect(getQuarterNumber(2, 26), 2);
      expect(getHizbTextByPage(1), 'الحزب ١');
      expect(getCurrentHizbTextForPage(42), isNotEmpty);
    });

    test('bounds checking', () {
      expect(() => getSurahName(0), throwsArgumentError);
      expect(() => getSurahName(115), throwsArgumentError);
      expect(() => getPageData(0), throwsArgumentError);
      expect(() => getPageData(605), throwsArgumentError);
    });
  });

  group('verse helpers (Warsh numbering)', () {
    test('getVerse', () {
      // The basmalah is not a numbered verse of Al-Fatihah in Warsh.
      expect(normalizeArabicText(getVerse(1, 1)), contains('الحمد'));
      expect(normalizeArabicText(getVerse(1, 2)), contains('الرحمن'));
      expect(
        normalizeArabicText(getVerse(2, 254)),
        contains(normalizeArabicText('لا تأخذه سنة')),
      );
      expect(
        getVerse(2, 254, verseEndSymbol: true),
        contains('۝٢٥٤'),
      );
    });

    test('end symbol', () {
      expect(getVerseEndSymbol(255), '۝٢٥٥');
      expect(getVerseEndSymbol(255, arabicNumeral: false), '۝255');
    });

    test('sajdas are flagged on their Warsh verses', () {
      final repository = QuranRepository.instance;
      expect(repository.verseAt(7, 206).sajda, isTrue);
      expect(repository.verseAt(38, 23).sajda, isTrue);
      // The KFGQPC Warsh text marks the sajda of Fussilat on 41:36.
      expect(repository.verseAt(41, 36).sajda, isTrue);
      expect(repository.verseAt(41, 37).sajda, isFalse);
      expect(repository.verseAt(84, 21).sajda, isTrue);
      expect(repository.verseAt(96, 20).sajda, isTrue);
    });
  });

  group('Hafs verse map', () {
    test('maps Warsh verses to the Hafs verses that hold their text', () {
      final repository = QuranRepository.instance;
      expect(repository.hafsVersesOf(1, 1), [2]);
      expect(repository.hafsVersesOf(1, 7), [7]);
      expect(repository.hafsVersesOf(2, 1), [1, 2]);
      expect(repository.hafsVersesOf(2, 253), [255]);
      expect(repository.hafsVersesOf(2, 254), [255]);
      expect(repository.hafsVersesOf(2, 255), [256]);
      expect(repository.hafsVersesOf(2, 285), [286]);
    });

    test('every Warsh verse maps to existing Hafs verses', () {
      final repository = QuranRepository.instance;
      for (var s = 1; s <= totalSurahCount; s++) {
        for (var a = 1; a <= getVerseCount(s); a++) {
          final hafs = repository.hafsVersesOf(s, a);
          expect(hafs, isNotEmpty, reason: '$s:$a');
          for (final h in hafs) {
            expect(h, inInclusiveRange(1, 286), reason: '$s:$a');
          }
        }
      }
    });
  });

  group('warsh tajweed', () {
    /// The words of (surah, ayah) that carry [rule], as text.
    List<String> wordsWith(int surah, int ayah, WarshTajweed rule) {
      final text = QuranRepository.instance.warshTextOf(surah, ayah);
      final colours = WarshTajweedAnnotator.annotate(text);
      final out = <String>[];
      var start = 0;
      for (var i = 0; i <= text.length; i++) {
        if (i == text.length || text[i] == ' ') {
          if (colours.sublist(start, i).contains(rule)) {
            out.add(text.substring(start, i));
          }
          start = i + 1;
        }
      }
      return out;
    }

    test('the madds follow the Warsh lengths', () {
      // «أَلَٓمِّٓ»: opening letters, six counts by necessity
      expect(wordsWith(2, 1, WarshTajweed.maddLazim), hasLength(1));
      // «سَوَآءٌ» and the long connecting madd «عَلَيْهِمُۥٓ»: six counts
      expect(wordsWith(2, 5, WarshTajweed.maddMushba).length, greaterThan(2));
      // «ءَامَنَّا»: madd badal, and «ٱلَاخِرِ» after naql
      expect(wordsWith(2, 7, WarshTajweed.maddJaiz).length, 3);
      // «حَوْلَهُۥ»: the short connecting madd
      expect(wordsWith(2, 16, WarshTajweed.maddHarakatan), hasLength(1));
    });

    test('noon, meem and qalqalah', () {
      // «مَنْ يَّقُولُ»: the noon merges, the yeh carries the ghunnah
      final idgham = wordsWith(2, 7, WarshTajweed.idgham);
      expect(idgham.first, startsWith('مَ'));
      // ghunnah on «ٱلنَّاسِ», «يَّقُولُ» and «ءَامَنَّا», and the ikhfa of
      // the meem before the beh in «هُم بِمُومِنِينَ»
      expect(wordsWith(2, 7, WarshTajweed.ghunna), hasLength(4));
      expect(wordsWith(2, 7, WarshTajweed.ghunna).last, 'هُم');
      // «لَا رَيْبَ»: the beh bounces where the reader stops
      expect(wordsWith(2, 1, WarshTajweed.qalqala), isNotEmpty);
    });

    test('the article lam and Allah stay plain', () {
      for (final w in wordsWith(1, 1, WarshTajweed.idgham)) {
        fail('unexpected idgham in «$w»');
      }
    });

    test('every verse is coloured and carries over to the 2.1 text',
        () async {
      final repo = QuranRepository.instance;
      await repo.ensureEdition(MushafTextEdition.v21);
      var plain = 0;
      for (var s = 1; s <= totalSurahCount; s++) {
        for (var a = 1; a <= getVerseCount(s); a++) {
          final pages = repo.pagesOfVerse(s, a);
          final lines = repo.pageTextOf(pages.first).lines;
          for (var l = 0; l < lines.length; l++) {
            final pieces = lines[l].pieces;
            for (var i = 0; i < pieces.length; i++) {
              if (pieces[i].surah != s || pieces[i].ayah != a) continue;
              final v3 = repo.tajweedOfPiece(pages.first, l, i);
              final v21 = repo.tajweedOfPiece(
                pages.first,
                l,
                i,
                MushafTextEdition.v21,
              );
              expect(v3.length, pieces[i].text.length);
              if (v3.any((c) => c != null) && v21.every((c) => c == null)) {
                plain++;
              }
            }
          }
        }
      }
      expect(plain, lessThan(5));
    });
  });

  group('mushaf text', () {
    test('every page has its lines, 15 on all but the first two', () {
      final repository = QuranRepository.instance;
      for (var p = 1; p <= totalPagesCount; p++) {
        final lines = repository.pageTextOf(p).lines;
        expect(lines.length, p <= 2 ? 8 : 15, reason: 'page $p');
      }
    });

    test('every verse is on the page the atlas gives, and ends once', () {
      final repository = QuranRepository.instance;
      for (var s = 1; s <= totalSurahCount; s++) {
        for (var a = 1; a <= getVerseCount(s); a++) {
          final pages = repository.pagesOfVerse(s, a);
          expect(pages, isNotEmpty, reason: '$s:$a');
          expect(pages.first, getPageNumber(s, a), reason: '$s:$a');
          var ends = 0;
          for (final p in pages) {
            for (final line in repository.pageTextOf(p).lines) {
              for (final piece in line.pieces) {
                if (piece.surah == s &&
                    piece.ayah == a &&
                    piece.text.endsWith(verseEndMark(a))) {
                  ends++;
                }
              }
            }
          }
          expect(ends, 1, reason: '$s:$a');
          expect(repository.warshTextOf(s, a), isNotEmpty, reason: '$s:$a');
        }
      }
    });

    test('every surah has its title line', () {
      final titles = <int>[];
      for (var p = 1; p <= totalPagesCount; p++) {
        for (final line in QuranRepository.instance.pageTextOf(p).lines) {
          if (line.kind == MushafLineKind.surahTitle) titles.add(line.surah);
        }
      }
      expect(titles, [for (var s = 1; s <= totalSurahCount; s++) s]);
    });

    test('page 1 holds the seven verses of Al-Fatihah', () {
      final page = QuranRepository.instance.pageTextOf(1);
      expect(page.lines.first.kind, MushafLineKind.surahTitle);
      expect(page.lines[1].kind, MushafLineKind.basmala);
      for (var a = 1; a <= 7; a++) {
        expect(page.hasVerse(1, a), isTrue, reason: '1:$a');
      }
    });

    test('a verse can run on over a page break', () {
      expect(QuranRepository.instance.pagesOfVerse(20, 86), [317, 318]);
    });

    test('page 604 holds the last three surahs', () {
      final lines = QuranRepository.instance.pageTextOf(604).lines;
      final verses = [for (final l in lines) ...l.pieces];
      expect(verses.first.surah, 112);
      expect(verses.last.surah, 114);
      expect(verses.last.ayah, 6);
    });

    test('the verse-end mark uses Arabic-Indic digits', () {
      expect(verseEndMark(1), '۝١');
      expect(verseEndMark(286), '۝٢٨٦');
    });
  });

  group('search fold (quran-engine conformance)', () {
    test('matches every shared conformance vector', () {
      final fixture = jsonDecode(
        File('test/fixtures/search_fold.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final vector in fixture['vectors'] as List<dynamic>) {
        final v = vector as Map<String, dynamic>;
        final input = v['input'] as String;
        expect(SearchFold.searchKey(input), v['search_key'],
            reason: 'searchKey: ${v['note']}');
        expect(SearchFold.matchFold(input), v['match_fold'],
            reason: 'matchFold: ${v['note']}');
        expect(SearchFold.looseKey(input), v['loose_key'],
            reason: 'looseKey: ${v['note']}');
      }
    });

    test('both spellings of الرحمن reach the same ayahs', () {
      final strict = searchWords('الرحمن', limit: 1000);
      final viaAlif = searchWords('الرحمان', limit: 1000);
      expect(strict['occurences'], greaterThan(0));
      expect(strict['loose'], isFalse);
      // The typed الرحمان only matches through the flagged loose fallback.
      expect(viaAlif['loose'], isTrue);
      // The loose fold also folds bare alifs, so it reaches every strict hit
      // (and may reach more, e.g. الرحمان with a bare alif).
      expect(viaAlif['occurences'],
          greaterThanOrEqualTo(strict['occurences'] as int));
      String key(Map<String, dynamic> h) => '${h['sora']}:${h['aya_no']}';
      final looseKeys = (viaAlif['result'] as List<dynamic>)
          .map((h) => key(h as Map<String, dynamic>))
          .toSet();
      for (final h in strict['result'] as List<dynamic>) {
        expect(looseKeys, contains(key(h as Map<String, dynamic>)));
      }
    });
  });

  group('normalization & search', () {
    test('normalizers', () {
      expect(normalizeArabicText('الرَّحْمَٰنِ'), 'الرحمن');
      expect(removeDiacritics('بِسْمِ'), 'بسم');
      expect(normalise('ٱلرَّحْمَٰنِ'), contains('رحمن'));
    });

    test('searchWords finds ayat al-kursi by its Warsh numbers', () {
      final results = searchWords('لا تأخذه سنة ولا نوم');
      expect(results['occurences'], greaterThan(0));
      final first = (results['result'] as List).first as Map;
      expect(first['sora'], 2);
      expect(first['aya_no'], 254);
    });

    test('a phrase at a verse split is found in the verse that holds it', () {
      // Warsh ends 2:253 at الحي القيوم, inside the Hafs verse 2:255.
      final hits = (searchWords('الحي القيوم', limit: 50)['result'] as List)
          .cast<Map>()
          .map((h) => '${h['sora']}:${h['aya_no']}')
          .toSet();
      expect(hits, contains('2:253'));
    });

    test('searchWords handles spaces and limit', () {
      final results = searchWords('وتلك حدود', limit: 3);
      expect((results['result'] as List).length, lessThanOrEqualTo(3));
      expect(results['occurences'], greaterThan(0));
    });

    test('empty query', () {
      expect(searchWords('')['occurences'], 0);
    });
  });

  group('gap-aware hit testing (quran-engine)', () {
    // One band, three RTL words in reading order: A right, B middle, C left.
    final band = LineBand(top: 0, bottom: 10, words: const [
      WordBox(left: 80, right: 100, key: '1:1:0'), // A (first in reading order)
      WordBox(left: 50, right: 70, key: '1:1:1'), // B
      WordBox(left: 20, right: 40, key: '1:1:2'), // C
    ]);

    test('exact ink wins', () {
      expect(QuranHitTest.gapAwareHit([band], 90, 5), '1:1:0');
      expect(QuranHitTest.gapAwareHit([band], 55, 5), '1:1:1');
    });

    test('the gap splits 60/40 towards the preceding word', () {
      // Gap between A (left edge 80) and B (right edge 70): width 10.
      // The 60% share of A reaches down to x = 80 - 6 = 74.
      expect(QuranHitTest.gapAwareHit([band], 76, 5), '1:1:0');
      expect(QuranHitTest.gapAwareHit([band], 72, 5), '1:1:1');
    });

    test('margins belong to the outermost words', () {
      expect(QuranHitTest.gapAwareHit([band], 120, 5), '1:1:0');
      expect(QuranHitTest.gapAwareHit([band], 0, 5), '1:1:2');
    });

    test('off the band, the nearest line answers', () {
      final other = LineBand(top: 20, bottom: 30, words: const [
        WordBox(left: 80, right: 100, key: '1:2:0'),
      ]);
      expect(QuranHitTest.gapAwareHit([band, other], 90, 15), '1:1:0');
      expect(QuranHitTest.gapAwareHit([band, other], 90, 25), '1:2:0');
    });
  });

  group('layered style stack (quran-engine)', () {
    test('higher layers win; handles undo exactly their rule', () {
      final engine = StyleEngine();
      engine.addRule(const StyleRule(
        target: StyleTarget(surah: 2),
        layer: StyleLayer.theme,
        textColor: Color(0xFF111111),
      ));
      final highlight = engine.addRule(const StyleRule(
        target: StyleTarget.ayah(2, 255),
        layer: StyleLayer.highlight,
        textColor: Color(0xFF222222),
        backgroundColor: Color(0xFF333333),
      ));

      var resolved = engine.resolve(surah: 2, ayah: 255, wordIndex: 0);
      expect(resolved.textColor, const Color(0xFF222222));

      // Removing the handle falls back to the theme layer.
      expect(engine.remove(highlight), isTrue);
      resolved = engine.resolve(surah: 2, ayah: 255, wordIndex: 0);
      expect(resolved.textColor, const Color(0xFF111111));
      expect(resolved.backgroundColor, isNull);
    });

    test('specific selectors beat generic ones inside a layer', () {
      final engine = StyleEngine();
      engine.addRule(const StyleRule(
        target: StyleTarget(surah: 2),
        layer: StyleLayer.highlight,
        textColor: Color(0xFF111111),
      ));
      engine.addRule(const StyleRule(
        target: StyleTarget.word(2, 255, 3),
        layer: StyleLayer.highlight,
        textColor: Color(0xFF444444),
      ));

      expect(engine.resolve(surah: 2, ayah: 255, wordIndex: 3).textColor,
          const Color(0xFF444444));
      expect(engine.resolve(surah: 2, ayah: 255, wordIndex: 0).textColor,
          const Color(0xFF111111));
    });

    test('an ayah background is a band, not a per-word background', () {
      final engine = StyleEngine();
      engine.addRule(const StyleRule(
        target: StyleTarget.ayah(2, 255),
        layer: StyleLayer.highlight,
        backgroundColor: Color(0xFF333333),
      ));

      expect(engine.resolve(surah: 2, ayah: 255).backgroundColor,
          const Color(0xFF333333));
      expect(engine.resolve(surah: 2, ayah: 255, wordIndex: 0).backgroundColor,
          isNull);
    });

    test('revision changes on add and remove', () {
      final engine = StyleEngine();
      final before = engine.revision;
      final handle = engine.addRule(const StyleRule(
        target: StyleTarget.ayah(1, 1),
        layer: StyleLayer.selection,
        backgroundColor: Color(0xFF000000),
      ));
      expect(engine.revision, greaterThan(before));
      engine.remove(handle);
      expect(engine.revision, greaterThan(before + 1));
    });
  });
}
