import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/songs/data/song_view.dart';

void main() {
  group('SongView.effectiveVisible', () {
    const all = ['s', 'a', 't', 'b'];
    final defaults = {'s', 'a', 't', 'b'};

    test('null selection falls back to score defaults', () {
      const v = SongView();
      expect(v.effectiveVisible(all, {'s', 'a'}), {'s', 'a'});
    });

    test('explicit selection is intersected with current parts', () {
      const v = SongView(visiblePartIds: {'t', 'x'}); // x no longer exists
      expect(v.effectiveVisible(all, defaults), {'t'});
    });

    test('never returns empty (falls back to all)', () {
      const v = SongView(visiblePartIds: {'gone'});
      expect(v.effectiveVisible(all, defaults), all.toSet());
    });
  });

  group('SongView round-trip', () {
    test('encode/decode preserves selection, lens and presets', () {
      const v = SongView(
        visiblePartIds: {'t'},
        lens: NotationLens.tab,
        presets: [
          SongViewPreset(name: 'Solo', partIds: {'t'}, lens: NotationLens.chords),
        ],
      );
      final back = SongView.decode(v.encode());
      expect(back.visiblePartIds, {'t'});
      expect(back.lens, NotationLens.tab);
      expect(back.presets.single.name, 'Solo');
      expect(back.presets.single.partIds, {'t'});
      expect(back.presets.single.lens, NotationLens.chords);
    });

    test('decode tolerates null/garbage', () {
      expect(SongView.decode(null).visiblePartIds, isNull);
      expect(SongView.decode('not json').lens, NotationLens.staff);
    });

    test('empty visible set is coerced to null (never persist all-hidden)', () {
      const v = SongView(visiblePartIds: {});
      final back = SongView.decode(v.encode());
      expect(back.visiblePartIds, isNull);
    });
  });

  group('NotationLens.parse', () {
    test('maps tokens, defaults to staff', () {
      expect(NotationLens.parse('tab'), NotationLens.tab);
      expect(NotationLens.parse('chords'), NotationLens.chords);
      expect(NotationLens.parse('bogus'), NotationLens.staff);
    });
  });
}
