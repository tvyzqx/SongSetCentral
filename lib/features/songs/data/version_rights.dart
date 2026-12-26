/// What the person may do with a version. The server decides; this only keeps
/// buttons away that it would refuse (docs/KONZEPT 4a).
library;

import 'package:songsetcentral/db/app_database.dart';

const String policyLocked = 'locked';
const String policyLeaders = 'leaders';
const String policyAll = 'all';

/// Whether the person leads [group]: as its leader or as an admin of its
/// organization.
bool leadsGroup(Workspace group, Organization? organization) =>
    group.myRole == 'admin' || organization?.myRole == 'admin';

/// The edit policy of new versions of [group].
String defaultPolicy(Workspace group) =>
    group.versionPolicy ?? (group.kind == 'band' ? policyAll : policyLeaders);

class VersionRights {
  const VersionRights({
    required this.edit,
    required this.delete,
    required this.changePolicy,
    required this.chooseDefault,
  });

  /// Rights on [version], which belongs to [group] (null = personal).
  factory VersionRights.of(
    SongVersion version, {
    Workspace? group,
    Organization? organization,
  }) {
    if (version.workspaceId == null) {
      return const VersionRights(
          edit: true, delete: true, changePolicy: false, chooseDefault: false);
    }
    if (group == null || (group.myRole == null && organization?.myRole != 'admin')) {
      return const VersionRights(
          edit: false, delete: false, changePolicy: false, chooseDefault: false);
    }
    if (version.inSet) {
      final may = version.editPolicy != policyLocked &&
          (leadsGroup(group, organization) || group.myRole == 'planner');
      return VersionRights(
          edit: may, delete: may, changePolicy: false, chooseDefault: false);
    }
    final leader = leadsGroup(group, organization);
    return VersionRights(
      edit: switch (version.editPolicy) {
        policyLocked => false,
        policyAll => true,
        _ => leader,
      },
      delete: leader && version.editPolicy != policyLocked,
      changePolicy: leader,
      chooseDefault: leader || defaultPolicy(group) == policyAll,
    );
  }

  final bool edit;
  final bool delete;
  final bool changePolicy;
  final bool chooseDefault;
}

/// Whether the person may add a version to [group].
bool mayCreateVersion(Workspace group, Organization? organization) =>
    leadsGroup(group, organization) ||
    (group.myRole != null && defaultPolicy(group) == policyAll);
