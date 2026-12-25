import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:songsetcentral/features/practice/core/pitch_range.dart';
import 'package:songsetcentral/features/practice/core/practice_range_provider.dart';
import 'package:songsetcentral/features/practice/data/range_history.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('entry JSON round-trips', () {
    final entry = RangeHistoryEntry(
      date: DateTime(2026, 7, 13, 9, 30),
      lowMidi: 50,
      highMidi: 71,
    );
    final restored = RangeHistoryEntry.fromJson(entry.toJson());
    expect(restored.date, entry.date);
    expect(restored.lowMidi, 50);
    expect(restored.highMidi, 71);
  });

  test('record appends and coalesces same-day entries (latest wins)',
      () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(rangeHistoryProvider('voice').notifier);
    await container.read(rangeHistoryProvider('voice').future);

    await notifier.record(PitchRange(lowMidi: 48, highMidi: 72));
    await notifier.record(PitchRange(lowMidi: 48, highMidi: 74));

    final entries = container.read(rangeHistoryProvider('voice')).value!;
    expect(entries.length, 1); // same calendar day → replaced
    expect(entries.single.highMidi, 74);
  });

  test('history persists across containers and is keyed per profile',
      () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(rangeHistoryProvider('voice').future);
    await container
        .read(rangeHistoryProvider('voice').notifier)
        .record(PitchRange(lowMidi: 48, highMidi: 72));

    final reloaded = ProviderContainer();
    addTearDown(reloaded.dispose);
    final voice = await reloaded.read(rangeHistoryProvider('voice').future);
    expect(voice.length, 1);
    final guitar = await reloaded.read(rangeHistoryProvider('guitar').future);
    expect(guitar, isEmpty);
  });

  test('garbage JSON falls back to an empty history', () async {
    SharedPreferences.setMockInitialValues(
        {'practice_range_history_voice': 'not json'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(await container.read(rangeHistoryProvider('voice').future), isEmpty);
  });

  test('setting the practice range records a history entry', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(practiceRangeProvider('voice').future);

    await container
        .read(practiceRangeProvider('voice').notifier)
        .set(PitchRange(lowMidi: 50, highMidi: 70));

    final entries = await container.read(rangeHistoryProvider('voice').future);
    expect(entries.length, 1);
    expect(entries.single.lowMidi, 50);
    expect(entries.single.highMidi, 70);
  });
}
