import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../quran/presentation/views/quran_view.dart';

/// The home screen: the Quran index on the app's glass background.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppGlassBackground(child: QuranView());
  }
}
