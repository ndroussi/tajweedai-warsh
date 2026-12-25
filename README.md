# Tajweed AI

A Flutter app for reading the Quran in the Warsh reading, with verse search,
tajweed colours and audio.

## Features

- Verse search by Arabic text or English translation, on the home tab.
- Quran pages drawn from the King Fahd Complex Warsh text, in its Warsh 3.0
  font or a Maghribi script, with tajweed colours, tafsir, notes and audio
  from ten Warsh reciters.

## Setup

1. Install Flutter (Dart SDK 3.13 or later) and run `flutter pub get`.
2. Create `quranlab.json` in the project root. It is git-ignored; never commit it.

   ```json
   {
     "QURANLAB_KEY": "<your mobile key>",
     "QURANLAB_DESKTOP_KEY": "<your desktop key>"
   }
   ```

3. Run with `flutter run --dart-define-from-file=quranlab.json`
   (the VS Code launch configurations already pass this).

## Before you ship

- Set up release signing: the Android release build is still signed with the
  debug key. The application ID is `com.tanweerai.tajweed` on every platform.
- Check the licences of `quran_tarteel` and the Quran Lab TajweedFormer SDK:
  both restrict commercial use.
