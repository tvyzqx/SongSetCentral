import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_envelope.freezed.dart';
part 'sync_envelope.g.dart';

/// The kind of mutation a [SyncEnvelope] carries.
enum SyncOp { insert, update, delete }

/// A single pending mutation in the offline outbox (Phase 8 sync).
///
/// Serialized to JSON for the outbox table and the Supabase reconcile RPC.
/// Modeled with `freezed` + `json_serializable` so value equality, `copyWith`
/// and (de)serialization are all generated — the pattern the AI DTOs and other
/// sync payloads will reuse.
@freezed
abstract class SyncEnvelope with _$SyncEnvelope {
  const factory SyncEnvelope({
    required String id,
    required String entity,
    required String entityId,
    required SyncOp op,
    required Map<String, dynamic> payload,
    required DateTime updatedAt,
    @Default(false) bool synced,
  }) = _SyncEnvelope;

  factory SyncEnvelope.fromJson(Map<String, dynamic> json) =>
      _$SyncEnvelopeFromJson(json);
}
