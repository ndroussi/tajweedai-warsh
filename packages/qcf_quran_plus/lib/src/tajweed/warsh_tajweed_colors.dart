import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'warsh_tajweed.dart';

/// Whether the mushaf text shows its tajweed colours. Pages and verse texts
/// listen to it and redraw when it changes.
///
/// The app saves the choice itself and restores it at startup.
class WarshTajweedController extends ValueNotifier<bool> {
  WarshTajweedController._() : super(true);

  /// The shared instance.
  static final WarshTajweedController instance = WarshTajweedController._();
}

/// The colours of the Warsh tajweed key, taken from the coloured Warsh
/// mushaf's printed key and made a little brighter for a screen.
extension WarshTajweedColor on WarshTajweed {
  /// The colour of this rule on a light page.
  Color get lightColor => switch (this) {
        WarshTajweed.maddLazim => const Color(0xFF7B1E45),
        WarshTajweed.maddJaiz => const Color(0xFFD5502B),
        WarshTajweed.maddMushba => const Color(0xFFCC1A52),
        WarshTajweed.maddHarakatan => const Color(0xFFB36A1F),
        WarshTajweed.ghunna => const Color(0xFF13804A),
        WarshTajweed.idgham => const Color(0xFF8E8E8B),
        WarshTajweed.tafkhim => const Color(0xFF0F5E68),
        WarshTajweed.qalqala => const Color(0xFF1A68BA),
      };

  /// The colour of this rule on a dark page: lighter, so it reads on the
  /// dark background.
  Color get darkColor => switch (this) {
        WarshTajweed.maddLazim => const Color(0xFFD889B0),
        WarshTajweed.maddJaiz => const Color(0xFFF08A63),
        WarshTajweed.maddMushba => const Color(0xFFF2708F),
        WarshTajweed.maddHarakatan => const Color(0xFFE0A35E),
        WarshTajweed.ghunna => const Color(0xFF86D67F),
        WarshTajweed.idgham => const Color(0xFF9C9C98),
        WarshTajweed.tafkhim => const Color(0xFF4FC7B8),
        WarshTajweed.qalqala => const Color(0xFF8DB0FF),
      };

  /// The colour of this rule on a light or dark page.
  Color colorFor({required bool isDark}) => isDark ? darkColor : lightColor;
}
