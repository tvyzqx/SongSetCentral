// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sync_envelope.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SyncEnvelope {

 String get id; String get entity; String get entityId; SyncOp get op; Map<String, dynamic> get payload; DateTime get updatedAt; bool get synced;
/// Create a copy of SyncEnvelope
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SyncEnvelopeCopyWith<SyncEnvelope> get copyWith => _$SyncEnvelopeCopyWithImpl<SyncEnvelope>(this as SyncEnvelope, _$identity);

  /// Serializes this SyncEnvelope to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SyncEnvelope&&(identical(other.id, id) || other.id == id)&&(identical(other.entity, entity) || other.entity == entity)&&(identical(other.entityId, entityId) || other.entityId == entityId)&&(identical(other.op, op) || other.op == op)&&const DeepCollectionEquality().equals(other.payload, payload)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.synced, synced) || other.synced == synced));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entity,entityId,op,const DeepCollectionEquality().hash(payload),updatedAt,synced);

@override
String toString() {
  return 'SyncEnvelope(id: $id, entity: $entity, entityId: $entityId, op: $op, payload: $payload, updatedAt: $updatedAt, synced: $synced)';
}


}

/// @nodoc
abstract mixin class $SyncEnvelopeCopyWith<$Res>  {
  factory $SyncEnvelopeCopyWith(SyncEnvelope value, $Res Function(SyncEnvelope) _then) = _$SyncEnvelopeCopyWithImpl;
@useResult
$Res call({
 String id, String entity, String entityId, SyncOp op, Map<String, dynamic> payload, DateTime updatedAt, bool synced
});




}
/// @nodoc
class _$SyncEnvelopeCopyWithImpl<$Res>
    implements $SyncEnvelopeCopyWith<$Res> {
  _$SyncEnvelopeCopyWithImpl(this._self, this._then);

  final SyncEnvelope _self;
  final $Res Function(SyncEnvelope) _then;

/// Create a copy of SyncEnvelope
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? entity = null,Object? entityId = null,Object? op = null,Object? payload = null,Object? updatedAt = null,Object? synced = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entity: null == entity ? _self.entity : entity // ignore: cast_nullable_to_non_nullable
as String,entityId: null == entityId ? _self.entityId : entityId // ignore: cast_nullable_to_non_nullable
as String,op: null == op ? _self.op : op // ignore: cast_nullable_to_non_nullable
as SyncOp,payload: null == payload ? _self.payload : payload // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,synced: null == synced ? _self.synced : synced // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SyncEnvelope].
extension SyncEnvelopePatterns on SyncEnvelope {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SyncEnvelope value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SyncEnvelope() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SyncEnvelope value)  $default,){
final _that = this;
switch (_that) {
case _SyncEnvelope():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SyncEnvelope value)?  $default,){
final _that = this;
switch (_that) {
case _SyncEnvelope() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String entity,  String entityId,  SyncOp op,  Map<String, dynamic> payload,  DateTime updatedAt,  bool synced)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SyncEnvelope() when $default != null:
return $default(_that.id,_that.entity,_that.entityId,_that.op,_that.payload,_that.updatedAt,_that.synced);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String entity,  String entityId,  SyncOp op,  Map<String, dynamic> payload,  DateTime updatedAt,  bool synced)  $default,) {final _that = this;
switch (_that) {
case _SyncEnvelope():
return $default(_that.id,_that.entity,_that.entityId,_that.op,_that.payload,_that.updatedAt,_that.synced);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String entity,  String entityId,  SyncOp op,  Map<String, dynamic> payload,  DateTime updatedAt,  bool synced)?  $default,) {final _that = this;
switch (_that) {
case _SyncEnvelope() when $default != null:
return $default(_that.id,_that.entity,_that.entityId,_that.op,_that.payload,_that.updatedAt,_that.synced);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SyncEnvelope implements SyncEnvelope {
  const _SyncEnvelope({required this.id, required this.entity, required this.entityId, required this.op, required final  Map<String, dynamic> payload, required this.updatedAt, this.synced = false}): _payload = payload;
  factory _SyncEnvelope.fromJson(Map<String, dynamic> json) => _$SyncEnvelopeFromJson(json);

@override final  String id;
@override final  String entity;
@override final  String entityId;
@override final  SyncOp op;
 final  Map<String, dynamic> _payload;
@override Map<String, dynamic> get payload {
  if (_payload is EqualUnmodifiableMapView) return _payload;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_payload);
}

@override final  DateTime updatedAt;
@override@JsonKey() final  bool synced;

/// Create a copy of SyncEnvelope
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SyncEnvelopeCopyWith<_SyncEnvelope> get copyWith => __$SyncEnvelopeCopyWithImpl<_SyncEnvelope>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SyncEnvelopeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SyncEnvelope&&(identical(other.id, id) || other.id == id)&&(identical(other.entity, entity) || other.entity == entity)&&(identical(other.entityId, entityId) || other.entityId == entityId)&&(identical(other.op, op) || other.op == op)&&const DeepCollectionEquality().equals(other._payload, _payload)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.synced, synced) || other.synced == synced));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entity,entityId,op,const DeepCollectionEquality().hash(_payload),updatedAt,synced);

@override
String toString() {
  return 'SyncEnvelope(id: $id, entity: $entity, entityId: $entityId, op: $op, payload: $payload, updatedAt: $updatedAt, synced: $synced)';
}


}

/// @nodoc
abstract mixin class _$SyncEnvelopeCopyWith<$Res> implements $SyncEnvelopeCopyWith<$Res> {
  factory _$SyncEnvelopeCopyWith(_SyncEnvelope value, $Res Function(_SyncEnvelope) _then) = __$SyncEnvelopeCopyWithImpl;
@override @useResult
$Res call({
 String id, String entity, String entityId, SyncOp op, Map<String, dynamic> payload, DateTime updatedAt, bool synced
});




}
/// @nodoc
class __$SyncEnvelopeCopyWithImpl<$Res>
    implements _$SyncEnvelopeCopyWith<$Res> {
  __$SyncEnvelopeCopyWithImpl(this._self, this._then);

  final _SyncEnvelope _self;
  final $Res Function(_SyncEnvelope) _then;

/// Create a copy of SyncEnvelope
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? entity = null,Object? entityId = null,Object? op = null,Object? payload = null,Object? updatedAt = null,Object? synced = null,}) {
  return _then(_SyncEnvelope(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entity: null == entity ? _self.entity : entity // ignore: cast_nullable_to_non_nullable
as String,entityId: null == entityId ? _self.entityId : entityId // ignore: cast_nullable_to_non_nullable
as String,op: null == op ? _self.op : op // ignore: cast_nullable_to_non_nullable
as SyncOp,payload: null == payload ? _self._payload : payload // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,synced: null == synced ? _self.synced : synced // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
