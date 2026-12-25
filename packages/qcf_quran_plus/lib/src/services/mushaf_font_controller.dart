import 'package:flutter/foundation.dart';

import 'mushaf_text.dart';
import 'quran_repository.dart';

/// The typeface the mushaf is drawn in. Pages and verse texts listen to it
/// and redraw when it changes.
///
/// The app saves the choice itself and restores it at startup with
/// [select].
class MushafFontController extends ValueNotifier<MushafFont> {
  MushafFontController._() : super(MushafFont.kfgqpcV3);

  /// The shared instance.
  static final MushafFontController instance = MushafFontController._();

  /// Switches to [font] once the text it draws is loaded.
  Future<void> select(MushafFont font) async {
    await QuranRepository.instance.ensureEdition(font.edition);
    value = font;
  }
}
