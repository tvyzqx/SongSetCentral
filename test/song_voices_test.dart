import 'package:flutter_test/flutter_test.dart';
import 'package:songsetcentral/features/songs/data/song_voices.dart';

/// Lightweight stand-ins so the grouping tests don't need drift rows.
class _Voice {
  const _Voice(this.id, [this.parentId]);
  final String id;
  final String? parentId;
}

class _Attachment {
  const _Attachment(this.id, this.voiceId);
  final String id;
  final String? voiceId;
}

void main() {
  group('VoicePreset', () {
    test('keeps the conventional top-to-bottom score order', () {
      expect(VoicePreset.values, [
        VoicePreset.soprano,
        VoicePreset.mezzoSoprano,
        VoicePreset.alto,
        VoicePreset.tenor,
        VoicePreset.baritone,
        VoicePreset.bass,
      ]);
    });

    test('every preset has a unique stable key', () {
      final keys = VoicePreset.values.map((p) => p.key).toList();
      expect(keys.toSet().length, keys.length);
      expect(VoicePreset.soprano.key, 'soprano');
      expect(VoicePreset.bass.key, 'bass');
    });
  });

  group('divisiVoiceName', () {
    test('appends the part number to the base name', () {
      expect(divisiVoiceName('Bass', 1), 'Bass 1');
      expect(divisiVoiceName('Bass', 2), 'Bass 2');
      expect(divisiVoiceName('Sopran', 2), 'Sopran 2');
    });

    test('offers two parts by default', () {
      expect(kDivisiParts, 2);
    });
  });

  group('normalizeVoiceName', () {
    test('trims and collapses inner whitespace', () {
      expect(normalizeVoiceName('  Tenor   1  '), 'Tenor 1');
    });

    test('returns null for blank input', () {
      expect(normalizeVoiceName('   '), isNull);
      expect(normalizeVoiceName(''), isNull);
    });

    test('caps the length at 40', () {
      final long = 'a' * 60;
      expect(normalizeVoiceName(long)!.length, 40);
    });
  });

  group('nextVoicePosition', () {
    test('is 0 for an empty list', () {
      expect(nextVoicePosition(const []), 0);
    });

    test('is one past the current maximum', () {
      expect(nextVoicePosition([0, 1, 2]), 3);
      expect(nextVoicePosition([5, 2, 9]), 10);
    });
  });

  group('reorderIds', () {
    test('moves an item down (ReorderableListView convention)', () {
      expect(reorderIds(['a', 'b', 'c'], 0, 3), ['b', 'c', 'a']);
    });

    test('moves an item up', () {
      expect(reorderIds(['a', 'b', 'c'], 2, 0), ['c', 'a', 'b']);
    });

    test('out-of-range oldIndex returns an unchanged copy', () {
      final src = ['a', 'b'];
      final out = reorderIds(src, 5, 0);
      expect(out, src);
      expect(identical(out, src), isFalse);
    });
  });

  group('buildVoiceGroups', () {
    List<VoiceGroup<_Voice>> groups(List<_Voice> voices) =>
        buildVoiceGroups<_Voice>(
          voices: voices,
          id: (v) => v.id,
          parentId: (v) => v.parentId,
        );

    test('a section with no parts is undivided', () {
      final g = groups([const _Voice('bass')]);
      expect(g.length, 1);
      expect(g.first.section.id, 'bass');
      expect(g.first.parts, isEmpty);
      expect(g.first.isDivided, isFalse);
    });

    test('parts attach to their section in order, sections kept in order', () {
      final g = groups([
        const _Voice('sop'),
        const _Voice('bass'),
        const _Voice('bass1', 'bass'),
        const _Voice('bass2', 'bass'),
      ]);
      expect(g.map((x) => x.section.id), ['sop', 'bass']);
      expect(g[0].parts, isEmpty);
      expect(g[1].isDivided, isTrue);
      expect(g[1].parts.map((p) => p.id), ['bass1', 'bass2']);
    });

    test('an orphan part (section gone) becomes its own section', () {
      final g = groups([const _Voice('bass1', 'gone')]);
      expect(g.length, 1);
      expect(g.first.section.id, 'bass1');
      expect(g.first.parts, isEmpty);
    });

    test('a part of a part (not a section) is treated as a section', () {
      // bass2's parent is bass1, which itself has a parent → bass1 is not a
      // valid section, so bass2 falls back to being its own section.
      final g = groups([
        const _Voice('bass'),
        const _Voice('bass1', 'bass'),
        const _Voice('bass2', 'bass1'),
      ]);
      expect(g.map((x) => x.section.id), ['bass', 'bass2']);
      expect(g[0].parts.map((p) => p.id), ['bass1']);
    });
  });

  group('groupAttachmentsByVoice', () {
    List<VoiceBucket<_Voice, _Attachment>> group(
      List<_Voice> voices,
      List<_Attachment> attachments,
    ) =>
        groupAttachmentsByVoice<_Voice, _Attachment>(
          voices: voices,
          attachments: attachments,
          voiceId: (v) => v.id,
          attachmentVoiceId: (a) => a.voiceId,
        );

    test('buckets attachments under their voice in voice order', () {
      final buckets = group(
        [const _Voice('s'), const _Voice('a')],
        [
          const _Attachment('1', 'a'),
          const _Attachment('2', 's'),
          const _Attachment('3', 'a'),
        ],
      );
      // soprano, alto, then unassigned
      expect(buckets.length, 3);
      expect(buckets[0].voice!.id, 's');
      expect(buckets[0].attachments.map((a) => a.id), ['2']);
      expect(buckets[1].voice!.id, 'a');
      expect(buckets[1].attachments.map((a) => a.id), ['1', '3']);
      expect(buckets.last.isUnassigned, isTrue);
      expect(buckets.last.attachments, isEmpty);
    });

    test('keeps empty voice buckets', () {
      final buckets = group([const _Voice('s')], const []);
      expect(buckets.first.voice!.id, 's');
      expect(buckets.first.attachments, isEmpty);
    });

    test('null voiceId lands in the unassigned bucket', () {
      final buckets = group(
        [const _Voice('s')],
        [const _Attachment('1', null)],
      );
      expect(buckets.last.isUnassigned, isTrue);
      expect(buckets.last.attachments.map((a) => a.id), ['1']);
    });

    test('orphans (voice no longer exists) fall back to unassigned', () {
      final buckets = group(
        [const _Voice('s')],
        [const _Attachment('1', 'gone')],
      );
      expect(buckets.last.attachments.map((a) => a.id), ['1']);
    });

    test('preserves input order within a bucket', () {
      final buckets = group(
        [const _Voice('s')],
        [
          const _Attachment('3', 's'),
          const _Attachment('1', 's'),
          const _Attachment('2', 's'),
        ],
      );
      expect(buckets.first.attachments.map((a) => a.id), ['3', '1', '2']);
    });
  });
}
