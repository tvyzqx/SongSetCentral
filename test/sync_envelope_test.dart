import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/core/sync/sync_envelope.dart';

void main() {
  group('SyncEnvelope', () {
    final envelope = SyncEnvelope(
      id: 'abc',
      entity: 'songs',
      entityId: 'song-1',
      op: SyncOp.update,
      payload: const {'title': 'Hey Jude'},
      updatedAt: DateTime.utc(2026, 6, 5, 12, 30),
    );

    test('round-trips through JSON', () {
      final json = envelope.toJson();
      final restored = SyncEnvelope.fromJson(json);
      expect(restored, envelope);
      expect(restored.op, SyncOp.update);
      expect(restored.payload['title'], 'Hey Jude');
      expect(restored.synced, isFalse);
    });

    test('copyWith updates fields and preserves equality semantics', () {
      final synced = envelope.copyWith(synced: true);
      expect(synced.synced, isTrue);
      expect(synced, isNot(envelope));
      expect(synced.copyWith(synced: false), envelope);
    });
  });
}
