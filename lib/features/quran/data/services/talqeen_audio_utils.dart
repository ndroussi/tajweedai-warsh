import 'package:halaqa/features/quran/data/models/reciter_model.dart';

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
  static String? getAudioUrl(ReciterModel reciter, int surah, int verse) {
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

  // Verse-by-verse recordings in the Warsh reading whose files are numbered
  // by the Warsh verse count (SSSVVV), so verse N of the mushaf plays file N.
  // The other Warsh sets on everyayah (Ibrahim Al-Dosary, Yassin Al-Jazaery)
  // are numbered by the Hafs count and would drift from the page.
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
  ];
}
