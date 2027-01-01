import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/local_groups.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';

/// While the library shows a group on this device, new songs go into it, unless
/// the person switches that off.
class _IntoOpenGroup extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(currentGroupProvider);
    return true;
  }

  void set(bool into) => state = into;
}

final intoOpenGroupProvider =
    NotifierProvider<_IntoOpenGroup, bool>(_IntoOpenGroup.new);

/// The group on this device the library shows.
final openLocalGroupProvider = Provider<LocalGroup?>(
    (ref) => ref.watch(localGroupProvider(ref.watch(currentGroupProvider))));

/// Takes new songs into that group. Everything that makes songs for the
/// library calls it.
final takeNewSongsProvider =
    Provider<Future<void> Function(Iterable<String>)>((ref) => (ids) async {
          final open = ref.read(currentGroupProvider);
          if (open == null || !ref.read(intoOpenGroupProvider)) return;
          // Any other group is not one of these, and nothing happens.
          await ref
              .read(localGroupRepositoryProvider)
              .add(open, LocalKind.song, ids);
        });
