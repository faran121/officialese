import 'package:flutter_test/flutter_test.dart';
import 'package:officialese/features/replies/data/models/drafted_reply_dto.dart';
import 'package:officialese/features/replies/domain/entities/drafted_reply.dart';

void main() {
  group('DraftedReplyDto', () {
    test('parses a valid response and maps to entity', () {
      final dto = DraftedReplyDto.fromModelOutput(
        '```json\n'
        '{"reply_language":"de","content":"Sehr geehrte Damen und Herren"}\n'
        '```',
      );
      final entity = dto.toEntity(
        letterId: 'letter_1',
        intent: ReplyIntent.confirmReceipt,
      );

      expect(entity.replyLanguage, 'de');
      expect(entity.content, 'Sehr geehrte Damen und Herren');
      expect(entity.letterId, 'letter_1');
      expect(entity.status, DraftedReplyStatus.draft);
    });

    test('REJECTS missing or empty reply_language', () {
      expect(
        () => DraftedReplyDto.fromJson({'content': 'x'}),
        throwsA(isA<MalformedReplyException>()),
      );
      expect(
        () =>
            DraftedReplyDto.fromJson({'reply_language': '  ', 'content': 'x'}),
        throwsA(isA<MalformedReplyException>()),
      );
    });

    test('REJECTS missing or empty content', () {
      expect(
        () => DraftedReplyDto.fromJson({'reply_language': 'de'}),
        throwsA(isA<MalformedReplyException>()),
      );
      expect(
        () => DraftedReplyDto.fromJson({
          'reply_language': 'de',
          'content': '   ',
        }),
        throwsA(isA<MalformedReplyException>()),
      );
    });

    test('REJECTS non-JSON and non-object output', () {
      expect(
        () => DraftedReplyDto.fromModelOutput('Sorry, I could not draft this.'),
        throwsA(isA<MalformedReplyException>()),
      );
      expect(
        () => DraftedReplyDto.fromModelOutput('[1, 2, 3]'),
        throwsA(isA<MalformedReplyException>()),
      );
    });
  });
}
