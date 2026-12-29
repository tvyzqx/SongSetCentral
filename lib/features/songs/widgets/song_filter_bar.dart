import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Key, tempo and format, below the collections.
class SongFilterBar extends ConsumerWidget {
  const SongFilterBar({super.key});

  static const _tempos = [(null, 79), (80, 109), (110, 139), (140, null)];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final f = ref.watch(songFilterProvider);
    void set(SongFilter next) =>
        ref.read(songFilterProvider.notifier).state = next;
    String tempo((int?, int?) t) => switch (t) {
          (null, final to?) => l10n.filterTempoTo(to),
          (final from?, null) => l10n.filterTempoFrom(from),
          (final from, final to) => '$from–$to BPM',
        };
    final keys = ref.watch(songKeysProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12, vertical: AppTokens.space4),
      child: Wrap(
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Choice<String>(
            label: l10n.filterKey,
            value: f.key,
            values: {for (final k in keys) k: spelled(k)},
            onChanged: (k) => set(SongFilter(
                key: k,
                slowest: f.slowest,
                fastest: f.fastest,
                format: f.format)),
          ),
          _Choice<(int?, int?)>(
            label: l10n.filterTempo,
            value: f.slowest == null && f.fastest == null
                ? null
                : (f.slowest, f.fastest),
            values: {for (final t in _tempos) t: tempo(t)},
            onChanged: (t) => set(SongFilter(
                key: f.key, slowest: t?.$1, fastest: t?.$2, format: f.format)),
          ),
          _Choice<SongFormat>(
            label: l10n.filterFormat,
            value: f.format,
            values: {for (final x in SongFormat.values) x: x.label},
            onChanged: (x) => set(SongFilter(
                key: f.key,
                slowest: f.slowest,
                fastest: f.fastest,
                format: x)),
          ),
          if (!f.isEmpty)
            TextButton(
              onPressed: () => set(const SongFilter()),
              child: Text(l10n.settingsReset),
            ),
        ],
      ),
    );
  }
}

/// A chip that opens a list; shows what is chosen.
class _Choice<T extends Object> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final Map<T, String> values;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          MenuItemButton(
            onPressed: () => onChanged(null),
            child: Text(context.l10n.filterAny),
          ),
          for (final e in values.entries)
            MenuItemButton(
              onPressed: () => onChanged(e.key),
              trailingIcon:
                  e.key == value ? const Icon(Icons.check, size: 16) : null,
              child: Text(e.value),
            ),
        ],
        builder: (context, menu, _) => FilterChip(
          label: Text(value == null ? label : values[value] ?? '$value'),
          selected: value != null,
          onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
        ),
      );
}
