import 'dart:math';

import 'package:flutter/material.dart';
import 'package:halaqa/core/helpers/local_storage.dart';
import 'package:halaqa/core/theme/theme.dart';
import 'package:halaqa/generated/l10n.dart';
import 'package:qcf_quran_plus/qcf_quran_plus.dart';

/// Where the chosen mushaf font is saved.
const String kMushafFontKey = 'mushaf_font';

/// Restores the saved mushaf font. Call once the Quran data is loaded.
Future<void> restoreMushafFont() async {
  final id = await LocalStorage.getString(kMushafFontKey);
  await MushafFontController.instance.select(MushafFont.byId(id));
}

/// The translated name of [font].
String mushafFontName(S s, MushafFont font) => switch (font) {
      MushafFont.kfgqpcV3 => s.mushafFontKfgqpcV3Name,
      MushafFont.maghribi => s.mushafFontMaghribiName,
    };

String _mushafFontDescription(S s, MushafFont font) => switch (font) {
      MushafFont.kfgqpcV3 => s.mushafFontKfgqpcV3Desc,
      MushafFont.maghribi => s.mushafFontMaghribiDesc,
    };

/// Frosted-glass bottom sheet listing the mushaf fonts, each with its
/// translated name and the same random verse drawn in it.
class MushafFontSheet extends StatefulWidget {
  const MushafFontSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const MushafFontSheet(),
    );
  }

  @override
  State<MushafFontSheet> createState() => _MushafFontSheetState();
}

class _MushafFontSheetState extends State<MushafFontSheet> {
  final Random _random = Random();
  late (int, int) _verse = _pickVerse();
  bool _editionsReady = false;

  @override
  void initState() {
    super.initState();
    Future.wait([
      for (final e in MushafTextEdition.values)
        QuranRepository.instance.ensureEdition(e),
    ]).then((_) {
      if (mounted) setState(() => _editionsReady = true);
    });
  }

  /// A random verse of a few lines, so every preview shows real text.
  (int, int) _pickVerse() {
    final repo = QuranRepository.instance;
    while (true) {
      final surah = 1 + _random.nextInt(totalSurahCount);
      final ayah = 1 + _random.nextInt(getVerseCount(surah));
      final length = repo.warshTextOf(surah, ayah).length;
      if (length >= 50 && length <= 170) return (surah, ayah);
    }
  }

  Future<void> _choose(MushafFont font) async {
    await MushafFontController.instance.select(font);
    await LocalStorage.saveString(kMushafFontKey, font.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final (surah, ayah) = _verse;
    final reference =
        '${isArabic ? getSurahNameArabic(surah) : getSurahName(surah)} · '
        '${s.ayahNumber(ayah)}';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 660,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: GlassSurface(
              radius: 30,
              blurSigma: 10,
              tintOpacity: 1.08,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gradient header, as the other Quran sheets have it.
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          scheme.primary.withValues(alpha: 0.15),
                          scheme.primary.withValues(alpha: 0.04),
                        ],
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: scheme.onSurface.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.font_download_rounded,
                            color: scheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.mushafFontTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                reference,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: s.mushafFontShuffle,
                          icon: const Icon(Icons.shuffle_rounded, size: 20),
                          onPressed: () =>
                              setState(() => _verse = _pickVerse()),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ValueListenableBuilder<MushafFont>(
                      valueListenable: MushafFontController.instance,
                      builder: (context, current, _) => ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              s.mushafFontHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          for (final font in MushafFont.values) ...[
                            _FontCard(
                              name: mushafFontName(s, font),
                              description: _mushafFontDescription(s, font),
                              selected: font == current,
                              onTap: () => _choose(font),
                              preview: _editionsReady
                                  ? AyahText(
                                      key: ValueKey('$font-$surah-$ayah'),
                                      surah: surah,
                                      ayah: ayah,
                                      font: font,
                                      lineHeight: 40,
                                      maxLines: 4,
                                    )
                                  : const SizedBox(
                                      height: 40,
                                      child: Center(
                                        child: SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FontCard extends StatelessWidget {
  const _FontCard({
    required this.name,
    required this.description,
    required this.selected,
    required this.onTap,
    required this.preview,
  });

  final String name;
  final String description;
  final bool selected;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.10)
                : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.55)
                  : scheme.onSurface.withValues(alpha: 0.06),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected
                        ? scheme.primary
                        : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    size: 22,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: preview,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
