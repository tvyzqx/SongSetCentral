import 'package:drift/drift.dart';

import 'sync_columns.dart';

/// A single logged practice run.
class PracticeSessions extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text().nullable()();
  @override
  TextColumn get userId => text().nullable()();
  TextColumn get instrument => text().nullable()();
  TextColumn get mode =>
      text().withDefault(const Constant('free'))(); // free|loop|speed|feedback
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();
  IntColumn get tempoBpm => integer().nullable()();
  RealColumn get score => real().nullable()(); // 0..1 accuracy/success
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Saved A/B loop and smart-loop hot spots per song.
class LoopMarkers extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get songId => text()();
  TextColumn get label => text().nullable()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  BoolColumn get autoDetected => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Generated training plan and its items.
class PracticePlans extends Table with SyncColumns {
  TextColumn get id => text()();
  @override
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  DateTimeColumn get targetDate => dateTime().nullable()();
  IntColumn get weeklyMinutes => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class PracticePlanItems extends Table with SyncColumns {
  TextColumn get id => text()();
  TextColumn get planId => text()();
  TextColumn get songId => text().nullable()();
  TextColumn get focus => text().nullable()();
  IntColumn get suggestedMinutes => integer().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();

  /// The tempo to reach; null = the song's.
  IntColumn get tempoBpm => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Gamification: streaks, XP and unlocked achievements per user.
class PracticeGamification extends Table with SyncColumns {
  @override
  TextColumn get userId => text()();
  IntColumn get xp => integer().withDefault(const Constant(0))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  IntColumn get longestStreak => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPracticedOn => dateTime().nullable()();
  TextColumn get achievementsJson =>
      text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {userId};
}
