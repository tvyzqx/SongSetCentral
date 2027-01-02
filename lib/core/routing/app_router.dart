import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/routing/app_transitions.dart';
import 'package:songsetcentral/features/events/event_detail_screen.dart';
import 'package:songsetcentral/features/events/calendar_link_screen.dart';
import 'package:songsetcentral/features/events/events_screen.dart';
import 'package:songsetcentral/features/groups/local_group_screen.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/features/groups/delete_account_screen.dart';
import 'package:songsetcentral/features/groups/board_view.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/groups/organization_screen.dart';
import 'package:songsetcentral/features/groups/trash_screen.dart';
import 'package:songsetcentral/features/home/home_screen.dart';
import 'package:songsetcentral/features/home/home_shell.dart';
import 'package:songsetcentral/features/metronome/metronome_screen.dart';
import 'package:songsetcentral/features/tuner/tuner_screen.dart';
import 'package:songsetcentral/features/learn/learn_screens.dart';
import 'package:songsetcentral/features/chords/chords_screen.dart';
import 'package:songsetcentral/features/practice/practice_screen.dart';
import 'package:songsetcentral/features/practice/practice_session_screen.dart';
import 'package:songsetcentral/features/polls/poll_create_screen.dart';
import 'package:songsetcentral/features/polls/poll_detail_screen.dart';
import 'package:songsetcentral/features/polls/polls_screen.dart';
import 'package:songsetcentral/features/practice/intonation_trainer_screen.dart';
import 'package:songsetcentral/features/practice/speed_trainer_screen.dart';
import 'package:songsetcentral/features/practice/progress_screen.dart';
import 'package:songsetcentral/features/practice/range_screen.dart';
import 'package:songsetcentral/features/practice/sing_screen.dart';
import 'package:songsetcentral/features/practice/achievements_screen.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/exercises/exercise_screen.dart';
import 'package:songsetcentral/features/practice/exercises/exercise_trainer_screen.dart';
import 'package:songsetcentral/features/rehearsals/rehearsal_detail_screen.dart';
import 'package:songsetcentral/features/rehearsals/rehearsals_screen.dart';
import 'package:songsetcentral/features/settings/ai_songs_screen.dart';
import 'package:songsetcentral/features/settings/help_screen.dart';
import 'package:songsetcentral/features/settings/settings_screen.dart';
import 'package:songsetcentral/features/settings/shortcuts_screen.dart';
import 'package:songsetcentral/features/setlists/guests_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_song_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/settings/keys_screen.dart';
import 'package:songsetcentral/features/trash/own_trash_screen.dart';
import 'package:songsetcentral/features/songs/follow_screen.dart';
import 'package:songsetcentral/features/songs/import_screen.dart';
import 'package:songsetcentral/features/songs/pages_screen.dart';
import 'package:songsetcentral/features/songs/photo_pages_screen.dart';
import 'package:songsetcentral/features/songs/song_book_screen.dart';
import 'package:songsetcentral/features/songs/text_review_screen.dart';
import 'package:songsetcentral/features/songs/join_screen.dart';
import 'package:songsetcentral/features/songs/many_songs_screen.dart';
import 'package:songsetcentral/features/songs/notation_editor_screen.dart';
import 'package:songsetcentral/features/songs/score_text_screen.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/features/songs/song_info_screen.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/features/songs/split_book_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/version_editor_screen.dart';
import 'package:songsetcentral/features/practice/loop_player_screen.dart';
import 'package:songsetcentral/features/workspaces/workspaces_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// A page above the areas: it has the whole screen, without their navigation.
/// Its transition honors `MediaQuery.disableAnimations` — which `app.dart`
/// feeds from both the OS and the in-app reduce-motion setting.
GoRoute _page(
  String path,
  Widget Function(GoRouterState state) build, {
  List<RouteBase> routes = const [],
  bool fullscreen = false,
}) =>
    GoRoute(
      path: path,
      parentNavigatorKey: _rootKey,
      pageBuilder: (context, state) => appTransitionPage(
        key: state.pageKey,
        reduceMotion: MediaQuery.of(context).disableAnimations,
        fullscreen: fullscreen,
        child: build(state),
      ),
      routes: routes,
    );

String _id(GoRouterState state) => state.pathParameters['id']!;

StatefulShellBranch _area(
  String path,
  Widget screen, {
  List<RouteBase> routes = const [],
}) =>
    StatefulShellBranch(
      routes: [
        GoRoute(path: path, builder: (_, _) => screen, routes: routes),
      ],
    );

/// Top-level router. Uses a [StatefulShellRoute] so each of the five areas
/// keeps its place; everything opened from them lies above, see [_page].
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/home',
    observers: [TalkerRouteObserver(talker)],
    routes: [
      // The invitation page of a server opens its web app here; the part after
      // "#" never reaches the server's log.
      GoRoute(
        path: '/join/:token',
        redirect: (_, state) => Uri(
          path: '/collaborate/connect',
          queryParameters: {'link': state.pathParameters['token']},
        ).toString(),
      ),
      // Addresses of earlier versions, kept for bookmarks of the web app.
      GoRoute(path: '/profile', redirect: (_, _) => '/home/settings'),
      GoRoute(path: '/collaborate/setlists', redirect: (_, _) => '/setlists'),
      GoRoute(
        path: '/collaborate/setlists/:id',
        redirect: (_, state) => '/setlists/${_id(state)}',
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          _area('/home', const HomeScreen(), routes: [
            _page('help', (_) => const HelpScreen()),
            _page('keys', (_) => const KeysScreen()),
            _page('shortcuts', (_) => const ShortcutsScreen()),
            _page('settings', (_) => const SettingsScreen(), routes: [
              // Before ":section".
              _page('ai-songs', (_) => const AiSongsScreen()),
              _page('trash', (_) => const OwnTrashScreen()),
              _page(
                ':section',
                (state) => SettingsSectionScreen(
                  section: SettingsSection.values
                          .asNameMap()[state.pathParameters['section']] ??
                      SettingsSection.appearance,
                ),
              ),
            ]),
          ]),
          _area('/songs', const SongsScreen(), routes: [
            // Before ":id".
            _page('import', (_) => const ImportScreen()),
            _page('join', (_) => const JoinScreen()),
            _page(
              'many',
              (s) => ManySongsScreen(ids: [
                for (final id
                    in (s.uri.queryParameters['songs'] ?? '').split(','))
                  if (id.isNotEmpty) id,
              ]),
            ),
            _page(
              'photos',
              (s) => PhotoPagesScreen(
                songId: s.uri.queryParameters['song'],
                fileId: s.uri.queryParameters['file'],
              ),
            ),
            _page(
              'book',
              (s) => SongBookScreen(
                setlistId: s.uri.queryParameters['set'],
                songIds: [
                  for (final id
                      in (s.uri.queryParameters['songs'] ?? '').split(','))
                    if (id.isNotEmpty) id,
                ],
              ),
            ),
            _page('review', (_) => const ReviewScreen()),
            _page(
              ':id',
              (state) => SongDetailScreen(
                songId: _id(state),
                initialTab: SongTab.values
                    .asNameMap()[state.uri.queryParameters['tab']],
              ),
              routes: [
                _page('details', (s) => SongInfoScreen(songId: _id(s))),
                _page('edit', (s) => SongEditorScreen(songId: _id(s))),
                _page(
                  'version/:version',
                  (s) => VersionEditorScreen(
                    songId: _id(s),
                    versionId: s.pathParameters['version']!,
                  ),
                ),
                _page(
                  'pages/:attachment',
                  (s) => PagesScreen(
                    songId: _id(s),
                    attachmentId: s.pathParameters['attachment']!,
                  ),
                ),
                _page(
                  'split/:attachment',
                  (s) => SplitBookScreen(
                    songId: _id(s),
                    attachmentId: s.pathParameters['attachment']!,
                  ),
                ),
                _page(
                  'sing',
                  (s) => SingScreen(
                    songId: _id(s),
                    version: s.uri.queryParameters['version'],
                    keyOverride: s.uri.queryParameters['key'],
                    transpose:
                        int.tryParse(s.uri.queryParameters['t'] ?? '') ?? 0,
                    part: s.uri.queryParameters['part'],
                  ),
                ),
                _page('chords', (s) => TextReviewScreen(songId: _id(s))),
                _page('score-text', (s) => ScoreTextScreen(
                    songId: _id(s), version: s.uri.queryParameters['version'])),
                _page('notation-edit',
                    (s) => NotationEditorScreen(
                        songId: _id(s),
                        version: s.uri.queryParameters['version'],
                        part: s.uri.queryParameters['part'])),
                _page(
                  'stage',
                  (s) => StageScreen(
                    songId: _id(s),
                    transpose:
                        int.tryParse(s.uri.queryParameters['t'] ?? '') ?? 0,
                  ),
                  fullscreen: true,
                ),
                _page(
                  'loop',
                  // Receives the audio path via `extra`.
                  (s) => LoopPlayerScreen(
                    songId: _id(s),
                    path: s.extra as String? ?? '',
                  ),
                  fullscreen: true,
                ),
              ],
            ),
          ]),
          _area('/setlists', const SetlistsScreen(), routes: [
            _page(
              ':id',
              (s) => SetlistBuilderScreen(setlistId: _id(s)),
              routes: [
                _page(
                  'song',
                  (s) => SetlistSongScreen(
                    setlistId: _id(s),
                    itemId: s.uri.queryParameters['item'] ?? '',
                  ),
                ),
                _page('guests', (s) => GuestsScreen(setlistId: _id(s))),
                _page(
                  'run',
                  (s) => SetlistRunnerScreen(
                    setlistId: _id(s),
                    startItem: s.uri.queryParameters['item'],
                  ),
                  fullscreen: true,
                ),
              ],
            ),
          ]),
          _area('/practice', const PracticeScreen(), routes: [
            _page(
              'session',
              (s) => PracticeSessionScreen(
                  songId: s.uri.queryParameters['songId']),
            ),
            _page(
              'chords',
              (s) => ChordsScreen(
                  reverse: s.uri.queryParameters['from'] == 'grip'),
            ),
            _page('metronome', (_) => const MetronomeScreen()),
            _page('tuner', (_) => const TunerScreen()),
            _page('speed', (_) => const SpeedTrainerScreen()),
            _page('intonation', (_) => const IntonationTrainerScreen()),
            _page('vocal',
                (_) => const ExerciseTrainerScreen(profile: voiceProfile),
                routes: [
                  for (final page in ExercisePage.values)
                    _page(
                      page == ExercisePage.about
                          ? ':profile/:exercise'
                          : ':profile/:exercise/${page.name}',
                      (s) => ExerciseScreen(
                        profile: profileById(s.pathParameters['profile']!),
                        exerciseId: s.pathParameters['exercise']!,
                        page: page,
                      ),
                    ),
                ]),
            _page('learn', (_) => const LearnScreen(), routes: [
              _page('area/:id', (s) => LearnAreaScreen(area: _id(s))),
              _page('problem/:id', (s) => LearnProblemScreen(id: _id(s))),
              _page('card/:id', (s) => LearnCardScreen(id: _id(s))),
            ]),
            _page('range', (_) => const RangeScreen()),
            _page('progress', (_) => const ProgressScreen()),
            _page('achievements', (_) => const AchievementsScreen()),
          ]),
          _area('/collaborate', const WorkspacesScreen(), routes: [
            _page(
              'connect',
              (s) => ConnectScreen(
                link: s.uri.queryParameters['link'],
                server: s.uri.queryParameters['server'],
              ),
            ),
            _page('local/:id', (s) => LocalGroupScreen(groupId: _id(s))),
            _page('account/:id', (s) => DeleteAccountScreen(serverId: _id(s))),
            _page(
                'group/:id',
                (s) => GroupScreen(
                    groupId: _id(s),
                    board: s.uri.queryParameters['tab'] == 'board'),
                routes: [
              _page('follow', (s) => FollowScreen(groupId: _id(s)),
                  fullscreen: true),
              _page(
                'post',
                (s) => PostEditScreen(
                    groupId: _id(s), postId: s.uri.queryParameters['post']),
              ),
              _page('trash', (s) => TrashScreen(groupId: _id(s))),
            ]),
            _page('organization/:id',
                (s) => OrganizationScreen(organizationId: _id(s))),
            _page('calendar', (_) => const CalendarLinkScreen()),
            _page('events', (_) => const EventsScreen(), routes: [
              _page(':id', (s) => EventDetailScreen(eventId: _id(s))),
            ]),
            _page('rehearsals', (_) => const RehearsalsScreen(), routes: [
              _page(':id', (s) => RehearsalDetailScreen(rehearsalId: _id(s))),
            ]),
            _page('polls', (_) => const PollsScreen(), routes: [
              _page('new', (_) => const PollCreateScreen()),
              _page(':id', (s) => PollDetailScreen(pollId: _id(s))),
            ]),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
