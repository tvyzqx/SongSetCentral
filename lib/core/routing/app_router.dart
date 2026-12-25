import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/routing/app_transitions.dart';
import 'package:songsetcentral/features/events/event_detail_screen.dart';
import 'package:songsetcentral/features/events/events_screen.dart';
import 'package:songsetcentral/features/groups/connect_screen.dart';
import 'package:songsetcentral/features/groups/group_screen.dart';
import 'package:songsetcentral/features/home/home_shell.dart';
import 'package:songsetcentral/features/metronome/metronome_screen.dart';
import 'package:songsetcentral/features/tuner/tuner_screen.dart';
import 'package:songsetcentral/features/practice/practice_screen.dart';
import 'package:songsetcentral/features/practice/practice_session_screen.dart';
import 'package:songsetcentral/features/polls/poll_create_screen.dart';
import 'package:songsetcentral/features/polls/poll_detail_screen.dart';
import 'package:songsetcentral/features/polls/polls_screen.dart';
import 'package:songsetcentral/features/practice/intonation_trainer_screen.dart';
import 'package:songsetcentral/features/practice/speed_trainer_screen.dart';
import 'package:songsetcentral/features/practice/progress_screen.dart';
import 'package:songsetcentral/features/practice/achievements_screen.dart';
import 'package:songsetcentral/features/practice/core/practice_profile.dart';
import 'package:songsetcentral/features/practice/exercises/exercise_trainer_screen.dart';
import 'package:songsetcentral/features/rehearsals/rehearsal_detail_screen.dart';
import 'package:songsetcentral/features/rehearsals/rehearsals_screen.dart';
import 'package:songsetcentral/features/settings/profile_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/notation_editor_screen.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/songs/version_editor_screen.dart';
import 'package:songsetcentral/features/practice/loop_player_screen.dart';
import 'package:songsetcentral/features/workspaces/workspaces_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// A reduce-motion-aware page for pushed routes. Honors
/// `MediaQuery.disableAnimations` — which `app.dart` feeds from both the OS and
/// the in-app reduce-motion setting — so the page appears instantly when motion
/// is off. Otherwise a gentle fade, plus a slight upward slide for in-place
/// pushes (skipped for [fullscreen] routes like Stage Mode, where a clean
/// cross-fade reads better).
CustomTransitionPage<void> _appPage(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  bool fullscreen = false,
}) =>
    appTransitionPage(
      key: state.pageKey,
      reduceMotion: MediaQuery.of(context).disableAnimations,
      child: child,
      fullscreen: fullscreen,
    );

/// Top-level router. Uses a [StatefulShellRoute] so each tab keeps its own
/// navigation stack. Feature routes are nested under their branch as the app
/// grows (see PROJECT_PLAN.md phases). The four tab-root routes keep the default
/// page (tab switches are an indexed-stack, not a push); every pushed route
/// uses [_appPage] for a consistent, reduce-motion-aware transition.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/songs',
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/songs',
                builder: (context, state) => const SongsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    pageBuilder: (context, state) => _appPage(
                      context,
                      state,
                      SongDetailScreen(songId: state.pathParameters['id']!),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          SongEditorScreen(songId: state.pathParameters['id']!),
                        ),
                      ),
                      GoRoute(
                        path: 'version/:version',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          VersionEditorScreen(
                            songId: state.pathParameters['id']!,
                            versionId: state.pathParameters['version']!,
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'notation-edit',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          NotationEditorScreen(
                              songId: state.pathParameters['id']!),
                        ),
                      ),
                      GoRoute(
                        path: 'stage',
                        // Push above the shell so Stage Mode is truly
                        // full-screen (no bottom nav).
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          StageScreen(
                            songId: state.pathParameters['id']!,
                            transpose: int.tryParse(
                                    state.uri.queryParameters['t'] ?? '') ??
                                0,
                          ),
                          fullscreen: true,
                        ),
                      ),
                      GoRoute(
                        path: 'loop',
                        // Above the shell; receives the audio path via `extra`.
                        parentNavigatorKey: _rootKey,
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          LoopPlayerScreen(
                            songId: state.pathParameters['id']!,
                            path: state.extra as String? ?? '',
                          ),
                          fullscreen: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/practice',
                builder: (context, state) => const PracticeScreen(),
                routes: [
                  GoRoute(
                    path: 'session',
                    pageBuilder: (context, state) => _appPage(
                      context,
                      state,
                      PracticeSessionScreen(
                        songId: state.uri.queryParameters['songId'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'metronome',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const MetronomeScreen()),
                  ),
                  GoRoute(
                    path: 'tuner',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const TunerScreen()),
                  ),
                  GoRoute(
                    path: 'speed',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const SpeedTrainerScreen()),
                  ),
                  GoRoute(
                    path: 'intonation',
                    pageBuilder: (context, state) => _appPage(
                        context, state, const IntonationTrainerScreen()),
                  ),
                  GoRoute(
                    path: 'vocal',
                    pageBuilder: (context, state) => _appPage(context, state,
                        const ExerciseTrainerScreen(profile: voiceProfile)),
                  ),
                  GoRoute(
                    path: 'progress',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const ProgressScreen()),
                  ),
                  GoRoute(
                    path: 'achievements',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const AchievementsScreen()),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/collaborate',
                builder: (context, state) => const WorkspacesScreen(),
                routes: [
                  GoRoute(
                    path: 'connect',
                    pageBuilder: (context, state) => _appPage(
                      context,
                      state,
                      ConnectScreen(
                        link: state.uri.queryParameters['link'],
                        server: state.uri.queryParameters['server'],
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'group/:id',
                    pageBuilder: (context, state) => _appPage(context, state,
                        GroupScreen(groupId: state.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: 'organization/:id',
                    pageBuilder: (context, state) => _appPage(
                        context,
                        state,
                        OrganizationScreen(
                            organizationId: state.pathParameters['id']!)),
                  ),
                  GoRoute(
                    path: 'events',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const EventsScreen()),
                    routes: [
                      GoRoute(
                        path: ':id',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          EventDetailScreen(
                              eventId: state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'setlists',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const SetlistsScreen()),
                    routes: [
                      GoRoute(
                        path: ':id',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          SetlistBuilderScreen(
                              setlistId: state.pathParameters['id']!),
                        ),
                        routes: [
                          GoRoute(
                            path: 'run',
                            // Above the shell for a true full-screen runner.
                            parentNavigatorKey: _rootKey,
                            pageBuilder: (context, state) => _appPage(
                              context,
                              state,
                              SetlistRunnerScreen(
                                  setlistId: state.pathParameters['id']!),
                              fullscreen: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'rehearsals',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const RehearsalsScreen()),
                    routes: [
                      GoRoute(
                        path: ':id',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          RehearsalDetailScreen(
                              rehearsalId: state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'polls',
                    pageBuilder: (context, state) =>
                        _appPage(context, state, const PollsScreen()),
                    routes: [
                      GoRoute(
                        path: 'new',
                        pageBuilder: (context, state) =>
                            _appPage(context, state, const PollCreateScreen()),
                      ),
                      GoRoute(
                        path: ':id',
                        pageBuilder: (context, state) => _appPage(
                          context,
                          state,
                          PollDetailScreen(pollId: state.pathParameters['id']!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
