import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/features/events/event_detail_screen.dart';
import 'package:songsetcentral/features/events/events_screen.dart';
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
import 'package:songsetcentral/features/rehearsals/rehearsal_detail_screen.dart';
import 'package:songsetcentral/features/rehearsals/rehearsals_screen.dart';
import 'package:songsetcentral/features/settings/profile_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_builder_screen.dart';
import 'package:songsetcentral/features/setlists/setlist_runner_screen.dart';
import 'package:songsetcentral/features/setlists/setlists_screen.dart';
import 'package:songsetcentral/features/songs/song_detail_screen.dart';
import 'package:songsetcentral/features/songs/song_editor_screen.dart';
import 'package:songsetcentral/features/songs/songs_screen.dart';
import 'package:songsetcentral/features/songs/stage_screen.dart';
import 'package:songsetcentral/features/practice/loop_player_screen.dart';
import 'package:songsetcentral/features/workspaces/workspaces_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Top-level router. Uses a [StatefulShellRoute] so each tab keeps its own
/// navigation stack. Feature routes are nested under their branch as the app
/// grows (see PROJECT_PLAN.md phases).
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/songs',
    observers: [TalkerRouteObserver(talker)],
    routes: [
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
                    builder: (context, state) => SongDetailScreen(
                      songId: state.pathParameters['id']!,
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => SongEditorScreen(
                          songId: state.pathParameters['id']!,
                        ),
                      ),
                      GoRoute(
                        path: 'stage',
                        // Push above the shell so Stage Mode is truly
                        // full-screen (no bottom nav).
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) => StageScreen(
                          songId: state.pathParameters['id']!,
                          transpose: int.tryParse(
                                  state.uri.queryParameters['t'] ?? '') ??
                              0,
                        ),
                      ),
                      GoRoute(
                        path: 'loop',
                        // Above the shell; receives the audio path via `extra`.
                        parentNavigatorKey: _rootKey,
                        builder: (context, state) => LoopPlayerScreen(
                          songId: state.pathParameters['id']!,
                          path: state.extra as String? ?? '',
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
                    builder: (context, state) => PracticeSessionScreen(
                      songId: state.uri.queryParameters['songId'],
                    ),
                  ),
                  GoRoute(
                    path: 'metronome',
                    builder: (context, state) => const MetronomeScreen(),
                  ),
                  GoRoute(
                    path: 'tuner',
                    builder: (context, state) => const TunerScreen(),
                  ),
                  GoRoute(
                    path: 'speed',
                    builder: (context, state) => const SpeedTrainerScreen(),
                  ),
                  GoRoute(
                    path: 'intonation',
                    builder: (context, state) =>
                        const IntonationTrainerScreen(),
                  ),
                  GoRoute(
                    path: 'progress',
                    builder: (context, state) => const ProgressScreen(),
                  ),
                  GoRoute(
                    path: 'achievements',
                    builder: (context, state) => const AchievementsScreen(),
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
                    path: 'events',
                    builder: (context, state) => const EventsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => EventDetailScreen(
                          eventId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'setlists',
                    builder: (context, state) => const SetlistsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => SetlistBuilderScreen(
                          setlistId: state.pathParameters['id']!,
                        ),
                        routes: [
                          GoRoute(
                            path: 'run',
                            // Above the shell for a true full-screen runner.
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => SetlistRunnerScreen(
                              setlistId: state.pathParameters['id']!,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'rehearsals',
                    builder: (context, state) => const RehearsalsScreen(),
                    routes: [
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => RehearsalDetailScreen(
                          rehearsalId: state.pathParameters['id']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'polls',
                    builder: (context, state) => const PollsScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const PollCreateScreen(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => PollDetailScreen(
                          pollId: state.pathParameters['id']!,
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
