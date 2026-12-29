// What the lead of a group decides: copies when leaving, and the notice
// "May you share this?" when a song is given.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/data/group_rules.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart';
import 'package:songsetcentral/features/groups/leave_group_dialog.dart';
import 'package:songsetcentral/features/groups/share_song_dialog.dart';
import 'package:songsetcentral/features/songs/data/song_repository.dart';

import 'setlists_screen_test.dart' show harness;

Workspace _group(String kind, {String? copies, String? notice}) => Workspace(
      dirty: false,
      deleted: false,
      id: 'g',
      name: 'G',
      kind: kind,
      leaveCopies: copies,
      shareNotice: notice,
      revision: 0,
    );

void main() {
  test('by the kind of the group, unless the lead decided', () {
    for (final kind in groupKinds) {
      final band = kind == 'band';
      // null: an older server.
      for (final unset in [null, '']) {
        expect(copiesAllowed(_group(kind, copies: unset)), band, reason: kind);
        expect(asksRights(_group(kind, notice: unset)), !band, reason: kind);
      }
      expect(copiesAllowed(_group(kind, copies: 'yes')), isTrue);
      expect(copiesAllowed(_group(kind, copies: 'no')), isFalse);
      expect(asksRights(_group(kind, notice: 'yes')), isTrue);
      expect(asksRights(_group(kind, notice: 'no')), isFalse);
    }
  });

  test('leaders may always copy, members as the group says', () {
    for (final (role, copies, may) in [
      ('admin', 'no', true),
      ('planner', 'no', false),
      ('member', 'no', false),
      ('member', 'yes', true),
      ('member', '', false),
    ]) {
      final group =
          _group('choir', copies: copies).copyWith(myRole: Value(role));
      expect(mayCopyFrom(group, null), may, reason: '$role $copies');
    }
  });

  test('the server and the organization decide before the group', () {
    Organization org(String? copies, {String? role}) => Organization(
        id: 'o', name: 'O', myRole: role, copies: copies, personal: false, //
        dirty: false, deleted: false, revision: 0);
    final open = _group('band').copyWith(myRole: const Value('admin'));
    final shut = _group('choir', copies: 'no')
        .copyWith(myRole: const Value('member'));
    for (final (rule, openMay, shutMay) in [
      (null, true, false), // an older server
      ('groups', true, false),
      ('yes', true, true),
      ('no', false, false),
    ]) {
      expect(mayCopyFrom(open, org(rule, role: 'admin')), openMay,
          reason: '$rule');
      expect(mayCopyFrom(shut, org(rule)), shutMay, reason: '$rule');
      expect(copiesAllowed(shut, org(rule)), shutMay, reason: '$rule');
    }
  });

  late AppDatabase db;
  late SharedPreferences prefs;
  late WidgetRef ref;

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> group(String id, String kind, {bool knows = true}) =>
      db.into(db.workspaces).insertOnConflictUpdate(WorkspacesCompanion.insert(
          id: id,
          name: id,
          kind: Value(kind),
          serverId: const Value('s'),
          remoteId: Value(id),
          organizationId: const Value('o'),
          myRole: const Value('admin'),
          leaveCopies: Value(knows ? '' : null),
          shareNotice: Value(knows ? '' : null)));

  /// A page with a button that runs [action].
  Future<void> page(WidgetTester t,
      void Function(BuildContext context) action, {bool knows = true}) async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({'keep_copies': '{"lied":""}'});
    prefs = await SharedPreferences.getInstance();
    await db.into(db.organizations).insert(OrganizationsCompanion.insert(
        id: 'o',
        name: 'Verein',
        serverId: const Value('s'),
        remoteId: const Value('o'),
        myRole: const Value('member'),
        privateLibraries: Value(knows ? false : null)));
    await group('Band', 'band', knows: knows);
    await group('Chor', 'choir', knows: knows);
    await t.pumpWidget(harness(
        db,
        prefs,
        InheritedGoRouter(
            goRouter: GoRouter(routes: [
              GoRoute(path: '/', builder: (_, _) => const SizedBox()),
            ]),
            child: Scaffold(body: Consumer(builder: (context, r, _) {
          ref = r;
          r.watch(groupsProvider);
          r.watch(organizationsProvider);
          return TextButton(
              onPressed: () => action(context), child: const Text('go'));
        })))));
    await settle(t);
  }

  Future<void> done(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('the notice stands there for a choir, not for a band', (t) async {
    late Song song;
    await page(t, (context) => shareSongDialog(context, ref, song));
    final songs = SongRepository(db);
    song = (await songs.getSong(await songs.createSong(title: 'Lied')))!;
    await t.tap(find.text('go'));
    await settle(t);
    final notice = find.textContaining('May you share this?');
    expect(notice, findsNothing);
    await t.tap(find.text('Band'));
    await settle(t);
    expect(notice, findsNothing);
    await t.tap(find.text('Chor'));
    await settle(t);
    expect(notice, findsOneWidget);
    await done(t);
  });

  testWidgets('a choir asks nothing about copies, and marks do not count',
      (t) async {
    late Workspace group;
    await page(
        t,
        (context) => leaveGroup(
            context,
            ref,
            group,
            const WorkspaceMember(
                dirty: false,
                deleted: false,
                id: 'm',
                workspaceId: 'Chor',
                userId: 'u',
                role: 'member',
                revision: 0)));
    final songs = SongRepository(db);
    final id = await songs.createSong(title: 'Lied');
    await (db.update(db.songs)..where((s) => s.id.equals(id)))
        .write(SongsCompanion(serverId: const Value('s'), remoteId: Value(id)));
    for (final g in ['Band', 'Chor']) {
      await (db.delete(db.songShares)).go();
      await db.into(db.songShares).insert(SongSharesCompanion.insert(
          id: 'x$g',
          songRemoteId: id,
          organizationId: 'o',
          serverId: const Value('s'),
          remoteId: Value('x$g'),
          workspaceId: Value(g)));
      await (db.update(db.workspaces)..where((w) => w.id.equals(g)))
          .write(const WorkspacesCompanion(myRole: Value('member')));
      group = await (db.select(db.workspaces)..where((w) => w.id.equals(g)))
          .getSingle();
      await t.tap(find.text('go'));
      await settle(t);
      expect(find.byType(CheckboxListTile),
          g == 'Band' ? findsOneWidget : findsNothing);
      expect(find.textContaining('allows no copies'),
          g == 'Band' ? findsNothing : findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
    }
    await done(t);
  });

  for (final knows in [true, false]) {
    testWidgets('settings of a group, server ${knows ? 'new' : 'older'}',
        (t) async {
      late Organization organization;
      late Workspace group;
      await page(t,
          (context) => createGroupDialog(context, ref, organization, group: group),
          knows: knows);
      organization = await db.select(db.organizations).getSingle();
      group = await (db.select(db.workspaces)
            ..where((w) => w.id.equals('Chor')))
          .getSingle();
      await t.tap(find.text('go'));
      await settle(t);
      expect(find.text('Allow own copies'),
          knows ? findsOneWidget : findsNothing);
      expect(find.text('Usual (No)'), knows ? findsOneWidget : findsNothing);
      expect(find.text('Usual (Yes)'), knows ? findsOneWidget : findsNothing);
      await done(t);
    });
  }
}
