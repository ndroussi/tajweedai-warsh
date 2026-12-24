import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

Uint8List fixture(int page) =>
    File('test/fixtures/pages/${page.toString().padLeft(3, '0')}.qvp')
        .readAsBytesSync();

void main() {
  setUpAll(() async {
    QuranRepository.instance.debugAssetReader =
        (path) => File(path).readAsBytes();
    await QuranRepository.instance.ensureLoaded();
  });

  group('QVP1 decoder (quran-engine page format)', () {
    test('page 1 tables match the engine data', () {
      final p = decodeQvpPage(fixture(1));
      expect(p.number, 1);
      expect(p.width, 345);
      expect(p.height, 550);
      expect(p.words.length, 29); // every word of Al-Fatihah
      expect(p.words.first.key, '1:1:1');
      expect(p.words.first.text, 'بِسْمِ');
      expect(p.words.last.key, '1:7:9');
      // Seven ayah markers, one surah title.
      expect(p.decorations.where((d) => d.kind == QvpDecorationKind.ayahMark),
          hasLength(7));
      expect(p.decorations.where((d) => d.kind == QvpDecorationKind.surahName),
          hasLength(1));
    });

    test('page 604 holds the last three surahs', () {
      final p = decodeQvpPage(fixture(604));
      expect(p.lines.length, 15);
      expect({for (final w in p.words) w.surah}, {112, 113, 114});
      expect(p.words.last.surah, 114);
      expect(p.words.last.ayah, 6);
    });

    test('every path has finite geometry inside the page', () {
      for (final n in [1, 2, 42, 77, 604]) {
        final p = decodeQvpPage(fixture(n));
        for (var i = 0; i < p.paths.length; i++) {
          final b = p.pathBounds(i)!;
          expect(b.left, greaterThan(-20), reason: 'page $n path $i');
          expect(b.right, lessThan(p.width + 20), reason: 'page $n path $i');
          expect(b.top, greaterThan(-20), reason: 'page $n path $i');
          expect(b.bottom, lessThan(p.height + 20), reason: 'page $n path $i');
        }
      }
    });

    test('rejects bad bytes', () {
      expect(() => decodeQvpPage(Uint8List(10)),
          throwsA(isA<QvpFormatException>()));
      final bad = Uint8List.fromList(fixture(1));
      bad[0] = 0x58;
      expect(() => decodeQvpPage(bad), throwsA(isA<QvpFormatException>()));
      final truncated = fixture(1).sublist(0, 500);
      expect(
          () => decodeQvpPage(truncated), throwsA(isA<QvpFormatException>()));
    });

    // The checks of these Hafs page files against the verse records are
    // gone: the verse records are the Warsh ones (see warsh_data_test.dart).
  });

  group('ink layout', () {
    test('a printed line keeps its words inside the text block', () {
      final ink = InkPage(decodeQvpPage(fixture(77)));
      final layout = layoutPrintedLine(ink, 3);
      expect(layout.words, isNotEmpty);
      expect(layout.width, InkMetrics.blockWidth);
      for (final w in layout.words) {
        expect(w.box.left, greaterThan(-6));
        expect(w.box.right, lessThan(layout.width + 6));
      }
    });

    test('a passage wraps to the row width, right to left', () {
      final ink = InkPage(decodeQvpPage(fixture(42)));
      final items = collectAyah(ink, 2, 255);
      expect(items.words.length, greaterThan(40));
      expect(items.marker, isNotNull);
      final layout = layoutPassage([items], 160);
      expect(layout.height, greaterThan(InkMetrics.standardPitch * 3));
      for (final w in layout.words) {
        expect(w.box.right, lessThanOrEqualTo(160.5));
      }
      // The first word of the ayah is at the right edge of the first row.
      expect(layout.words.first.box.right, closeTo(160, 0.01));
    });
  });

  group('page store', () {
    test('loads, caches and bounds pages', () async {
      final store = PageInkStore.instance..debugReset();
      var reads = 0;
      store.debugBytesReader = (n) async {
        reads++;
        return fixture(n == 3 ? 42 : (n == 4 ? 77 : n));
      };
      final first = await store.load(1);
      expect(identical(await store.load(1), first), isTrue);
      expect(reads, 1);
      expect(store.isLoaded(1), isTrue);
      expect(store.peek(1), isNotNull);
      expect(() => store.load(0), throwsRangeError);
      store.debugReset();
    });

    test('rejects a page file that holds another page', () async {
      final store = PageInkStore.instance..debugReset();
      store.debugBytesReader = (n) async => fixture(2);
      await expectLater(store.load(1), throwsA(isA<QvpFormatException>()));
      store.debugReset();
    });

    test('surah names are bundled for all 114 surahs', () {
      for (var s = 1; s <= 114; s++) {
        final bytes =
            File('assets/surah_names/${s.toString().padLeft(3, '0')}.qvp')
                .readAsBytesSync();
        final p = decodeQvpPage(bytes);
        expect(p.decorations.single.kind, QvpDecorationKind.surahName);
        expect(p.decorations.single.surah, s);
      }
    });
  });

  group('QcfFontLoader adapter', () {
    test('keeps the qcf_quran_plus names and loads pages instead of fonts',
        () async {
      expect(QcfFontLoader.getBaseFontFamily(7), 'QCF4007_COLOR-Regular');
      expect(QcfFontLoader.getTajweedDarkFamily(7), 'QCF4007_COLOR-Regular-d');
      final store = PageInkStore.instance..debugReset();
      store.debugBytesReader = (n) async => fixture(n);
      expect(QcfFontLoader.isFontLoaded(2), isFalse);
      await QcfFontLoader.ensureFontLoaded(2);
      expect(QcfFontLoader.isFontLoaded(2), isTrue);
      expect(() => QcfFontLoader.ensureFontLoaded(0), throwsA(anything));
      var progress = 0.0;
      await QcfFontLoader.setupFontsAtStartup(
          onProgress: (p) => progress = p, mode: FontStorageMode.memoryOnly);
      expect(progress, 1.0);
      store.debugReset();
    });

    test('string helpers match qcf_quran_plus', () {
      expect('abc'.insert('X', 1), 'aXbc');
      expect('12'.toArabic(), '١٢');
    });
  });

  test('bundled data files are readable', () {
    final atlas = File('assets/data/atlas.json.gz').readAsBytesSync();
    expect(jsonDecode(utf8.decode(const GZipDecoder().decodeBytes(atlas))),
        isA<Map<String, dynamic>>());
  });
}
