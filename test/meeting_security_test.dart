import 'package:flutter_test/flutter_test.dart';
import 'package:halaqa/features/meeting/data/models/board_file_id.dart';
import 'package:halaqa/features/meeting/data/models/meeting_models.dart';
import 'package:halaqa/features/meeting/data/services/meeting_ice_config_manager.dart';
import 'package:halaqa/features/meeting/data/services/meeting_mushaf_extension.dart';

void main() {
  group('board file ids', () {
    test('accept the ids the app generates', () {
      expect(isSafeBoardFileId('0123456789abcdef'), isTrue);
      expect(isSafeBoardFileId('Lesson_1-b'), isTrue);
    });

    test('reject anything that could leave the cache folder', () {
      for (final id in <String?>[
        null,
        '',
        '..',
        '../secret',
        r'..\..\Documents\report',
        'a/b',
        r'a\b',
        'C:evil',
        'name.pdf',
        'with space',
        'a' * 65,
      ]) {
        expect(isSafeBoardFileId(id), isFalse, reason: '$id');
      }
    });
  });

  group('meeting codes', () {
    test('new rooms get a long random password', () {
      final a = MeetingSessionInfo.createNew();
      final b = MeetingSessionInfo.createNew();
      expect(a.password.length, MeetingSessionInfo.generatedPasswordLength);
      expect(a.password.length, greaterThanOrEqualTo(12));
      expect(a.password, isNot(b.password));
      expect(a.effectivePassword, a.password);
    });

    test('a generated code survives the share link round trip', () {
      final created = MeetingSessionInfo.createNew();
      for (final input in <String>[
        created.shortCode,
        created.shortLink,
        'halaqa://m/${created.shortCode}',
      ]) {
        final parsed = MeetingSessionInfo.tryParseInput(input);
        expect(parsed, isNotNull, reason: input);
        expect(parsed!.id, created.id);
        expect(parsed.password, created.password);
        expect(parsed.isHost, isFalse);
      }
    });

    test('older 4-character codes still parse', () {
      final parsed = MeetingSessionInfo.tryParseInput('HLQ-7F3A-9B2C');
      expect(parsed?.id, 'HLQ-7F3A');
      expect(parsed?.password, '9B2C');
    });

    test('a code without a password is rejected', () {
      expect(MeetingSessionInfo.tryParseInput('HLQ-7F3A'), isNull);
      expect(MeetingSessionInfo.tryParseInput('SOMEROOM'), isNull);
      expect(MeetingSessionInfo.tryParseInput('halaqa://m/SOMEROOM'), isNull);
      expect(MeetingSessionInfo.tryParseInput('   '), isNull);
    });
  });

  group('relay configuration', () {
    test('keeps only encrypted relays', () {
      expect(
        MeetingIceConfigManager.parseRelays(
          'wss://a.example, ws://plain.example ,https://x.example,wss://b.example,wss://a.example',
        ),
        ['wss://a.example', 'wss://b.example'],
      );
    });

    test('falls back to the defaults', () {
      expect(
        MeetingIceConfigManager.parseRelays(''),
        MeetingIceConfigManager.defaultRelays,
      );
      expect(
        MeetingIceConfigManager.parseRelays('ws://plain.example'),
        MeetingIceConfigManager.defaultRelays,
      );
    });

    test('ships no TURN credentials', () {
      for (final server in MeetingIceConfigManager.iceServers) {
        expect(server.username, isNull);
        expect(server.credential, isNull);
        expect(server.urls.every((u) => u.startsWith('stun:')), isTrue);
      }
    });
  });

  test('teacher-only message types cover every privileged action', () {
    expect(
      MeetingMushafExtension.hostOnlyTypes,
      containsAll(<String>[
        'pdf_offer',
        'html_offer',
        'recite_start',
        'notes_request',
        'errors_request',
        'snapshot_sync',
      ]),
    );
    // Messages students legitimately send must stay open.
    for (final type in <String>[
      'peer_caps',
      'notes_sync',
      'errors_sync',
      'recite_sync',
      'pdf_need',
      'html_need',
      'snapshot_request',
      'html_dom_event',
    ]) {
      expect(MeetingMushafExtension.hostOnlyTypes.contains(type), isFalse,
          reason: type);
    }
  });
}
