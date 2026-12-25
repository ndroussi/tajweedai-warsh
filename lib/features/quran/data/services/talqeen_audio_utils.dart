import 'package:halaqa/features/quran/data/models/reciter_model.dart';
import 'package:halaqa/features/quran/data/services/reciter_audio_index.dart';

/// Talqeen-style verse-by-verse audio URL builder and reciter registry.
class TalqeenAudioUtils {
  TalqeenAudioUtils._();

  /// Formats [surah] and [verse] into a 6-digit code (`SSSVVV`).
  static String getAudioFileCode(int surah, int verse) {
    final s = surah.toString().padLeft(3, '0');
    final v = verse.toString().padLeft(3, '0');
    return '$s$v';
  }

  /// Resolves the highest available bitrate MP3 URL for [reciter], [surah], [verse].
  ///
  /// For a reciter recorded one file per surah this is the surah's file;
  /// the player cuts the verse out of it. `null` when the surah is not
  /// available for that reciter.
  static String? getAudioUrl(ReciterModel reciter, int surah, int verse) {
    if (reciter.isSurahBased) {
      return getSurahAudioUrl(reciter, surah);
    }
    final code = getAudioFileCode(surah, verse);

    final b128 = reciter.audioUrlBitRate128;
    if (b128 != null && b128.isNotEmpty) {
      return '$b128$code.mp3';
    }

    final b64 = reciter.audioUrlBitRate64;
    if (b64 != null && b64.isNotEmpty) {
      return '$b64$code.mp3';
    }

    final b32 = reciter.audioUrlBitRate32;
    if (b32 != null && b32.isNotEmpty) {
      return '$b32$code.mp3';
    }

    return null;
  }

  /// The full-surah file of [surah] for a reciter recorded one file per
  /// surah, or `null` when that surah is not available.
  static String? getSurahAudioUrl(ReciterModel reciter, int surah) {
    if (!reciter.isSurahBased) return null;
    if (!ReciterAudioIndex.instance.hasSurah(reciter.id, surah)) return null;
    return '${reciter.surahAudioUrl}${surah.toString().padLeft(3, '0')}.mp3';
  }

  static final List<ReciterModel> reciters =
      _rawAudios.map(ReciterModel.fromMap).toList(growable: false);

  static ReciterModel getById(String? id) {
    if (id == null || id.isEmpty) {
      return reciters.first;
    }
    return reciters.firstWhere(
      (r) => r.id == id,
      orElse: () => reciters.first,
    );
  }

  /// The reciter with [id], or `null` when there is none.
  static ReciterModel? findById(String id) {
    for (final r in reciters) {
      if (r.id == id) return r;
    }
    return null;
  }

  // Abdul Basit is recorded one file per verse (everyayah), numbered by the
  // Warsh count (SSSVVV), so verse N of the mushaf plays file N. The other
  // Warsh sets on everyayah are numbered by the Hafs count and would drift
  // from the page.
  //
  // The others are full-surah recordings (mp3quran.net) of all 114 surahs,
  // played verse by verse from the byte ranges in
  // assets/audio/warsh_verse_ranges.json (see ReciterAudioIndex).
  static const List<Map<String, dynamic>> _rawAudios = [
    {
      "id": "warsh_abdulbasit",
      "image_id": "11",
      "name_ar": "عبدالباسط عبدالصمد",
      "name_en": "Abdul Basit Abdul Samad",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "audio_url_bit_rate_32": "",
      "audio_url_bit_rate_64": "",
      "audio_url_bit_rate_128":
          "https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/",
    },
    {
      "id": "warsh_husary",
      "image_id": "32",
      "name_ar": "محمود خليل الحصري",
      "name_en": "Mahmoud Khalil Al-Husary",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/mahmoud-husary/r3/",
    },
    {
      "id": "warsh_qazabri",
      "image_id": "warsh_qazabri",
      "name_ar": "عمر القزابري",
      "name_en": "Omar Al-Qazabri",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/omar-kazabri/r1/",
    },
    {
      "id": "warsh_kouchi",
      "image_id": "warsh_kouchi",
      "name_ar": "العيون الكوشي",
      "name_en": "Al-Ayoun Al-Kouchi",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/laayoun-kouchi/r1/",
    },
    {
      "id": "warsh_dosari",
      "image_id": "warsh_dosari",
      "name_ar": "إبراهيم الدوسري",
      "name_en": "Ibrahim Al-Dosari",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/ibrahim-dosari/r1/",
    },
    {
      "id": "warsh_yassin",
      "image_id": "warsh_yassin",
      "name_ar": "ياسين الجزائري",
      "name_en": "Yassin Al-Jazairi",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/yassen-jazairi/r1/",
    },
    {
      "id": "warsh_saayed",
      "image_id": "warsh_saayed",
      "name_ar": "محمد سايد",
      "name_en": "Mohammad Saayed",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/muhammad-saayed/r1/",
    },
    {
      "id": "warsh_belalia",
      "name_ar": "رشيد بلعالية",
      "name_en": "Rachid Belalia",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/rachid-belalia/r1/",
    },
    {
      "id": "warsh_gharbi",
      "image_id": "warsh_gharbi",
      "name_ar": "مصطفى غربي",
      "name_en": "Mustapha Gharbi",
      "rewaya_ar": "ورش عن نافع",
      "rewaya_en": "Warsh from Nafi",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/mustapha-gharbi/r1/",
    },
    {
      "id": "warsh_deban",
      "image_id": "warsh_deban",
      "name_ar": "أحمد ديبان",
      "name_en": "Ahmad Deban",
      "rewaya_ar": "ورش عن نافع من طريق الأزرق",
      "rewaya_en": "Warsh from Nafi (Al-Azraq)",
      "musshaf_type_ar": "ورش",
      "musshaf_type_en": "Warsh",
      "surah_audio_url": "https://cdn.mp3quran.net/audio/ahmad-deeban/r7/",
    },
  ];
}
