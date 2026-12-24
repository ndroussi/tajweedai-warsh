# Tajweed AI

A Flutter app for Quran reading, recitation checking (tasmee) and live
teacher-student meetings.

## Features

- Quran pages with tajweed colours, tafsir, notes and audio.
- On-device recitation checking with per-word feedback and a session report.
- Voice search for verses.
- Peer-to-peer meetings (WebRTC) with a shared mushaf, PDF and HTML boards.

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

## Meeting configuration

All values are optional build-time defines (`--dart-define` or the JSON file above).

| Define | Purpose |
| --- | --- |
| `MEETING_RELAYS` | Comma-separated `wss://` signaling relays. Defaults to public Nostr relays. |
| `TURN_USER`, `TURN_PASS` | Credentials for your own TURN server. Without them only STUN is used, so some networks cannot connect. |
| `TURN_PROVIDER` | `metered` (default), `expressturn` or `custom`. |
| `TURN_URL` | TURN URL when `TURN_PROVIDER` is `custom`. |

No TURN credentials or remote server lists are built into the app.

## Before you ship

- Set up release signing: the Android release build is still signed with the
  debug key. The application ID is `com.tanweerai.tajweed` on every platform.
- Point `MeetingSessionInfo.shortLink` and `docs/index.html` at your own
  meeting-link page.
- Check the licences of `quran_tarteel` and the Quran Lab TajweedFormer SDK:
  both restrict commercial use.
