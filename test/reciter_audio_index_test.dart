import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halaqa/features/quran/data/services/reciter_audio_index.dart';
import 'package:halaqa/features/quran/data/services/talqeen_audio_utils.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // The package's data files, read from disk.
    QuranRepository.instance.debugAssetReader =
        (path) => File('packages/qcf_quran_plus/$path').readAsBytes();
    await QuranRepository.instance.ensureLoaded();
    await ReciterAudioIndex.instance.ensureLoaded();
  });

  test('there are ten reciters, all covering the whole Quran', () {
    final index = ReciterAudioIndex.instance;
    expect(TalqeenAudioUtils.reciters, hasLength(10));
    for (final r in TalqeenAudioUtils.reciters) {
      for (var s = 1; s <= totalSurahCount; s++) {
        expect(
          TalqeenAudioUtils.getAudioUrl(r, s, 1),
          isNotNull,
          reason: '${r.id} surah $s',
        );
        if (r.isSurahBased) {
          expect(index.hasSurah(r.id, s), isTrue, reason: '${r.id} $s');
        }
      }
    }
  });

  test('every verse of a full-surah reciter has its own byte range', () {
    final index = ReciterAudioIndex.instance;
    for (final r in TalqeenAudioUtils.reciters.where((r) => r.isSurahBased)) {
      for (var s = 1; s <= totalSurahCount; s++) {
        final count = getVerseCount(s);
        int? previousEnd;
        for (var a = 1; a <= count; a++) {
          final range = index.rangeOf(r.id, s, a);
          expect(range, isNotNull, reason: '${r.id} $s:$a');
          expect(range!.end, greaterThan(range.start), reason: '${r.id} $s:$a');
          if (previousEnd != null) {
            // Each verse starts where the previous one ends.
            expect(range.start, previousEnd, reason: '${r.id} $s:$a');
          }
          previousEnd = range.end;
        }
        // Warsh numbering: no range past the last verse of the mushaf.
        expect(index.rangeOf(r.id, s, count + 1), isNull);
      }
    }
  });

  test('full-surah reciters fetch from the surah file', () {
    final husary = TalqeenAudioUtils.findById('warsh_husary')!;
    expect(
      TalqeenAudioUtils.getAudioUrl(husary, 2, 254),
      'https://cdn.mp3quran.net/audio/mahmoud-husary/r3/002.mp3',
    );
  });

  test('Abdul Basit is still played one file per verse', () {
    final abdulBasit = TalqeenAudioUtils.getById(null);
    expect(abdulBasit.id, 'warsh_abdulbasit');
    expect(abdulBasit.isSurahBased, isFalse);
    expect(
      TalqeenAudioUtils.getAudioUrl(abdulBasit, 2, 254),
      'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/002254.mp3',
    );
  });

  test('reciter ids are unique and unknown ids are not found', () {
    final ids = TalqeenAudioUtils.reciters.map((r) => r.id).toList();
    expect(ids.toSet().length, ids.length);
    expect(TalqeenAudioUtils.findById('35'), isNull);
  });
}
