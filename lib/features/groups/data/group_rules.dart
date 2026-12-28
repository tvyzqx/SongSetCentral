import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/version_rights.dart';

/// What the lead of a group decided, or what fits its kind: a band shares
/// freely, choirs, orchestras and clubs often only borrowed their scores.
bool _rule(String? chosen, {required bool byKind}) => switch (chosen) {
      'yes' => true,
      'no' => false,
      _ => byKind,
    };

/// Whether members may copy songs of [group] for themselves, at any time and
/// when they leave. Its leaders always may: they keep the songs anyway.
bool copiesAllowed(Workspace group) =>
    _rule(group.leaveCopies, byKind: group.kind == 'band');

/// The same for this person.
bool mayCopyFrom(Workspace group, Organization? organization) =>
    copiesAllowed(group) || leadsGroup(group, organization);

/// Whether the app asks "May you share this?" when [group] gets a song.
bool asksRights(Workspace group) =>
    _rule(group.shareNotice, byKind: group.kind != 'band');
