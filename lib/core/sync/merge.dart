/// Three-way merging of one record: what this device has, what the server has,
/// and what both started from. Pure, because this is where data would get lost.
library;

import 'package:collection/collection.dart';

typedef Fields = Map<String, Object?>;

const _deep = DeepCollectionEquality();

/// Whether two field values are the same. Empty text, 0, an empty list and
/// "not set" all mean "nothing" on the server, so they are here too.
bool sameValue(Object? a, Object? b) => _deep.equals(_plain(a), _plain(b));

Object? _plain(Object? v) =>
    v == '' || v == 0 || v == false || (v is Iterable && v.isEmpty) || (v is Map && v.isEmpty)
        ? null
        : v is double && v == v.roundToDouble()
            ? v.toInt()
            : v;

class Merge {
  const Merge({required this.local, required this.base, required this.conflict});

  /// What the device keeps showing.
  final Fields local;

  /// The new common state: the server's.
  final Fields base;

  /// The server's values of fields both sides changed differently. Nothing of
  /// the record is sent while this is not empty.
  final Fields conflict;

  /// The fields to send.
  Fields get changes => changedFields(local, base);
}

Fields changedFields(Fields local, Fields base) => {
      for (final e in local.entries)
        if (!sameValue(e.value, base[e.key])) e.key: e.value,
    };

/// Merges field by field: a field only one side changed is taken from that
/// side; one both changed to different values is a conflict, where the local
/// value stays and the server's is kept beside it.
Merge mergeRecord({
  required Fields local,
  required Fields? base,
  required Fields remote,
}) {
  final before = base ?? const {};
  final merged = <String, Object?>{};
  final conflict = <String, Object?>{};
  for (final field in {...local.keys, ...remote.keys}) {
    final mine = local[field];
    final theirs = remote[field];
    final both = before[field];
    if (sameValue(mine, theirs)) {
      merged[field] = theirs;
    } else if (local.containsKey(field) && !sameValue(mine, both)) {
      merged[field] = mine;
      if (!sameValue(theirs, both)) conflict[field] = theirs;
    } else {
      merged[field] = theirs;
    }
  }
  return Merge(local: merged, base: {...remote}, conflict: conflict);
}

/// The conflict after another merge: a former one stays open until the person
/// decides or both sides agree.
Fields openConflicts(Merge merge, Fields? former) => {
      for (final e in (former ?? const <String, Object?>{}).entries)
        if (!sameValue(merge.local[e.key], merge.base[e.key]))
          e.key: merge.base[e.key],
      ...merge.conflict,
    };
