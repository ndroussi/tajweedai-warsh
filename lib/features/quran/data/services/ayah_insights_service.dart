import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:halaqa/features/quran/data/data/ar_tafsir_data.dart';
import 'package:halaqa/features/quran/data/data/en_tafsir_data.dart';
import 'package:halaqa/features/quran/data/data/translate.dart';
import 'package:halaqa/features/quran/data/models/tadabour_model.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

/// Offline service for Talqeen-style Tafsir, Translation, and Tadabbur & Action.
///
/// Callers pass Warsh verse numbers (the mushaf's own count). The bundled
/// tafsir, translation and tadabbur sources are numbered by the Hafs count,
/// so every lookup goes through the Warsh-to-Hafs verse map: a Warsh verse
/// that covers two Hafs verses shows both entries.
class AyahInsightsService {
  AyahInsightsService._();

  static final AyahInsightsService instance = AyahInsightsService._();

  Map<String, dynamic>? _cachedTadabourJson;

  /// The Hafs verses of [surah] that hold Warsh verse [verse].
  List<int> _hafs(int surah, int verse) =>
      QuranRepository.instance.hafsVersesOf(surah, verse);

  String _joined(int surah, int verse, String Function(int hafsVerse) one) =>
      _hafs(surah, verse).map(one).toSet().join('\n\n');

  /// Warsh verse numbers keyed by surah and Hafs verse.
  Map<int, List<int>>? _warshOfHafs;

  /// The Warsh verses of [surah] that hold Hafs verse [hafsVerse].
  List<int> warshVersesOfHafs(int surah, int hafsVerse) {
    final index = _warshOfHafs ??= () {
      final out = <int, List<int>>{};
      for (var s = 1; s <= totalSurahCount; s++) {
        for (var a = 1; a <= getVerseCount(s); a++) {
          for (final h in _hafs(s, a)) {
            (out[s * 1000 + h] ??= []).add(a);
          }
        }
      }
      return out;
    }();
    return index[surah * 1000 + hafsVerse] ?? [hafsVerse];
  }

  String getArabicTafsir(int surah, int verse) =>
      _joined(surah, verse, (h) => _arabicTafsir(surah, h));

  String getEnglishTafsir(int surah, int verse) =>
      _joined(surah, verse, (h) => _englishTafsir(surah, h));

  String getEnglishTranslation(int surah, int verse) =>
      _joined(surah, verse, (h) => _englishTranslation(surah, h));

  String _arabicTafsir(int surah, int verse) {
    try {
      final result = tafsir.firstWhere(
        (element) =>
            element['number'] == surah.toString() &&
            element['aya'] == verse.toString(),
        orElse: () => {'text': 'التفسير غير متوفر حالياً.'},
      );
      return result['text']?.toString() ?? 'التفسير غير متوفر حالياً.';
    } catch (_) {
      return 'حدث خطأ أثناء تحميل التفسير.';
    }
  }

  String _englishTafsir(int surah, int verse) {
    try {
      return enTafsir[surah - 1][verse - 1].toString();
    } catch (_) {
      return 'Tafsir not found.';
    }
  }

  String _englishTranslation(int surah, int verse) {
    try {
      final surahEntries = translateQuran[surah.toString()];
      if (surahEntries is List && verse - 1 < surahEntries.length) {
        return surahEntries[verse - 1]['text']?.toString() ??
            'Translation not found.';
      }
      return 'Translation not found.';
    } catch (_) {
      return 'Translation not found.';
    }
  }

  Future<List<TadabourModel>> getTadabourByPage({
    required int pageNumber,
    required bool isArabic,
  }) async {
    try {
      _cachedTadabourJson ??=
          jsonDecode(
                await rootBundle.loadString('assets/json/tadabour8.json'),
              )
              as Map<String, dynamic>;

      final key = isArabic ? 'tadbour_ar' : 'tadbour_en';
      final rawEntries = _cachedTadabourJson?[key];
      if (rawEntries is! List) return const [];

      return rawEntries
          .map((entry) {
            final map = Map<String, dynamic>.from(entry as Map);
            final pageValue = map['page_number'] ?? map['pageNumber'];
            final actualPage = pageValue is int
                ? pageValue
                : int.tryParse(pageValue?.toString() ?? '') ?? 0;
            // Hafs verse range -> Warsh verse range, and the Warsh page
            // where it starts. The Hafs verse text in ayah_name is dropped:
            // the sheet shows the verses from the Warsh mushaf instead.
            final model = TadabourModel.fromJson({
              ...map,
              'page_number': actualPage,
            });
            final sura = model.suraNumber, start = model.startAya;
            if (sura == null || start == null) return model;
            final end = model.endAya ?? start;
            final ws = warshVersesOfHafs(sura, start).first;
            final we = warshVersesOfHafs(sura, end).last;
            return TadabourModel(
              id: model.id,
              suraNumber: sura,
              pageNumber: getPageNumber(sura, ws),
              startAya: ws,
              endAya: we,
              type: model.type,
              typeId: model.typeId,
              number: model.number,
              text: model.text,
            );
          })
          .where((item) => item.pageNumber == pageNumber)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

