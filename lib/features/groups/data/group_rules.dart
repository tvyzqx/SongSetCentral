import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';

/// What the lead of a group decided, or what is usual.
bool _rule(String? chosen, {required bool byKind}) => switch (chosen) {
      'yes' => true,
      'no' => false,
      _ => byKind,
    };

/// What the server or the organization decided about copies for all its
/// groups; null = each group decides.
bool? copiesRule(Organization? organization) => switch (organization?.copies) {
      'yes' => true,
      'no' => false,
      _ => null,
    };

/// Whether members may copy songs of [group] for themselves, at any time and
/// when they leave. Where the group decides, its leaders always may: they keep
/// the songs anyway. Usual is: bands share freely, choirs, orchestras and clubs
/// often only borrowed their scores.
bool copiesAllowed(Workspace group, [Organization? organization]) =>
    copiesRule(organization) ??
    _rule(group.leaveCopies, byKind: group.kind == 'band');

/// The same for this person.
bool mayCopyFrom(Workspace group, Organization? organization) =>
    copiesRule(organization) ??
    (copiesAllowed(group) || leadsGroup(group, organization));

/// Whether the app asks "May you share this?" when [group] gets a song. Always,
/// unless the lead turned it off: bands share protected songs, too.
bool asksRights(Workspace group) =>
    _rule(group.shareNotice, byKind: true);
