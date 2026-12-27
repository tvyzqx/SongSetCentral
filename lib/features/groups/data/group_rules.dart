import 'package:songsetcentral/db/app_database.dart';

/// What the lead of a group decided, or what fits its kind: a band shares
/// freely, choirs, orchestras and clubs often only borrowed their scores.
bool _rule(String? chosen, {required bool byKind}) => switch (chosen) {
      'yes' => true,
      'no' => false,
      _ => byKind,
    };

/// Whether people who leave [group] may keep copies of its songs.
bool copiesAllowed(Workspace group) =>
    _rule(group.leaveCopies, byKind: group.kind == 'band');

/// Whether the app asks "May you share this?" when [group] gets a song.
bool asksRights(Workspace group) =>
    _rule(group.shareNotice, byKind: group.kind != 'band');
