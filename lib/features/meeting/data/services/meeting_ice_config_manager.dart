import 'package:p2p_rooms/p2p_rooms.dart';

/// Signaling relays and ICE (STUN) servers used by meetings.
///
/// Everything here is fixed at build time. The app never downloads a server
/// list at runtime and carries no TURN credentials: whoever controls those
/// servers sees who meets whom, so they must be chosen by the developer.
///
/// - Relays: override with `--dart-define=MEETING_RELAYS=wss://a,wss://b`.
/// - TURN: supply your own with `TURN_USER` / `TURN_PASS` (see
///   `P2PMeetingService.buildIceConfig`). Without TURN only STUN is used, so
///   peers behind strict NATs may fail to connect.
class MeetingIceConfigManager {
  MeetingIceConfigManager._();

  static const String _envRelays = String.fromEnvironment('MEETING_RELAYS');

  /// Public Nostr relays used when `MEETING_RELAYS` is not set.
  static const List<String> defaultRelays = [
    'wss://relay.damus.io',
    'wss://relay.primal.net',
    'wss://relay.snort.social',
  ];

  /// Public STUN servers. They need no credentials and only help peers
  /// discover their own public address.
  static const List<String> defaultStunUrls = [
    'stun:stun.l.google.com:19302',
    'stun:stun1.l.google.com:19302',
    'stun:stun.cloudflare.com:3478',
  ];

  /// Parses a comma-separated relay list, keeping only encrypted `wss://`
  /// URLs. Returns [defaultRelays] when nothing valid is left.
  static List<String> parseRelays(String raw) {
    final cleaned = <String>[];
    for (final part in raw.split(',')) {
      final url = part.trim();
      if (url.isEmpty || cleaned.contains(url)) continue;
      final uri = Uri.tryParse(url);
      if (uri == null || uri.scheme != 'wss' || uri.host.isEmpty) continue;
      cleaned.add(url);
    }
    return cleaned.isEmpty ? defaultRelays : List.unmodifiable(cleaned);
  }

  static final List<Uri> _relays = parseRelays(_envRelays)
      .map(Uri.parse)
      .toList(growable: false);

  static final List<IceServer> _iceServers = List<IceServer>.unmodifiable([
    IceServer(urls: defaultStunUrls),
  ]);

  static List<Uri> get relays => _relays;
  static List<IceServer> get iceServers => _iceServers;
}
