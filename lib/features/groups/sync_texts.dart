import 'package:flutter/material.dart';

import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/server_repository.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// What went wrong, in words.
String problemText(BuildContext context, Object error) {
  final l10n = context.l10n;
  if (error is! ServerException) return l10n.syncError;
  return switch (error.problem) {
    SyncProblem.offline => l10n.needsOnline,
    SyncProblem.signedOut => l10n.syncSignedOut,
    SyncProblem.appOutdated => l10n.syncAppOutdated,
    SyncProblem.notAServer => l10n.zentraleNotFound,
    _ when error.has('founder_invitation_required') => l10n.orgNewHint,
    SyncProblem.forbidden || SyncProblem.notFound => l10n.actionRefused,
    _ when error.has('invalid_password') => l10n.accountDeleteWrong,
    _ when error.has('last_admin') => l10n.lastLeader,
    _ => refusalText(context, error.code ?? error.problem.name),
  };
}

/// Why the server did not take a record ([RemoteColumns.syncError]).
String refusalText(BuildContext context, String code) {
  final l10n = context.l10n;
  return switch (code) {
    'storage_limit_reached' => l10n.problemStorage,
    'validation_file_size_limit' => l10n.problemTooLarge,
    'video' => l10n.mediaNoVideo,
    'leaders_only' => l10n.actionRefused,
    'validation_invalid_mime_type' => l10n.problemType,
    'not_allowed' || 'forbidden' || 'notFound' => l10n.actionRefused,
    _ => l10n.problemOther(code),
  };
}

/// Nobody is signed in there on this device.
bool signedOut(Server server) =>
    server.lastError == 'signedOut' || server.lastError == accountDeletedError;

String serverStatusText(
  BuildContext context,
  Server server, {
  required bool running,
  required int waiting,
}) {
  final l10n = context.l10n;
  if (running) return l10n.syncRunning;
  final state = switch (server.lastError) {
    null => waiting == 0 ? l10n.syncOk : null,
    'offline' => l10n.syncOffline,
    'signedOut' => l10n.syncSignedOut,
    accountDeletedError => l10n.syncAccountDeleted,
    'appOutdated' => l10n.syncAppOutdated,
    _ => l10n.syncError,
  };
  return [
    ?state,
    if (waiting > 0) l10n.syncWaiting(waiting),
  ].join(' · ');
}

String noticeText(BuildContext context, AppNotification notice) {
  final l10n = context.l10n;
  final args = ServerRepository.noticeArgs(notice);
  final name = '${args['name'] ?? ''}';
  return switch (notice.type.replaceFirst('sync.', '')) {
    'versionKeptAsCopy' => l10n.noticeVersionKept(name),
    'songKeptAsVersion' => l10n.noticeSongKept(name),
    'setKeptAsCopy' => l10n.noticeSetKept(name),
    'postNotSent' =>
      l10n.noticePostNotSent(name, '${args['text'] ?? ''}'),
    'dateKeptAsCopy' => l10n.noticeDateKept(name),
    'deletionUndone' => l10n.noticeDeletionUndone(name),
    'deletionRefused' => l10n.noticeDeletionRefused(name),
    'songWithdrawn' => l10n.noticeSongWithdrawn(name),
    _ => name,
  };
}

String groupKindName(BuildContext context, String kind) {
  final l10n = context.l10n;
  return switch (kind) {
    'band' => l10n.groupKindBand,
    'choir' => l10n.groupKindChoir,
    'orchestra' => l10n.groupKindOrchestra,
    'club' => l10n.groupKindClub,
    'school' => l10n.groupKindSchool,
    _ => l10n.groupKindOther,
  };
}

const groupKinds = ['band', 'choir', 'orchestra', 'club', 'school', 'other'];

String groupRoleName(BuildContext context, String? role) => switch (role) {
      'admin' => context.l10n.roleLeader,
      'planner' => context.l10n.rolePlanner,
      _ => context.l10n.roleMember,
    };

String organizationRoleName(BuildContext context, String? role) =>
    switch (role) {
      'admin' => context.l10n.roleAdmin,
      'librarian' => context.l10n.roleLibrarian,
      _ => context.l10n.roleMember,
    };

/// Runs [action] and shows what went wrong; true when it worked.
Future<bool> tryOnline(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } on ServerException catch (e) {
    if (context.mounted) {
      messenger
          .showSnackBar(SnackBar(content: Text(problemText(context, e))));
    }
    return false;
  }
}
