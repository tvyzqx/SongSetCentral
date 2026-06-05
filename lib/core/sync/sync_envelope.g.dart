// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_envelope.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SyncEnvelope _$SyncEnvelopeFromJson(Map<String, dynamic> json) =>
    _SyncEnvelope(
      id: json['id'] as String,
      entity: json['entity'] as String,
      entityId: json['entityId'] as String,
      op: $enumDecode(_$SyncOpEnumMap, json['op']),
      payload: json['payload'] as Map<String, dynamic>,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      synced: json['synced'] as bool? ?? false,
    );

Map<String, dynamic> _$SyncEnvelopeToJson(_SyncEnvelope instance) =>
    <String, dynamic>{
      'id': instance.id,
      'entity': instance.entity,
      'entityId': instance.entityId,
      'op': _$SyncOpEnumMap[instance.op]!,
      'payload': instance.payload,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'synced': instance.synced,
    };

const _$SyncOpEnumMap = {
  SyncOp.insert: 'insert',
  SyncOp.update: 'update',
  SyncOp.delete: 'delete',
};
