import 'package:flutter/material.dart';

import 'package:songsetcentral/core/styles/tokens.dart';

/// One of a few options, like [SegmentedButton] with the same parameters, but
/// it wraps into further lines: with large text or on a narrow phone, segments
/// would break the words.
class WrappingChoice<T> extends StatelessWidget {
  const WrappingChoice({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.emptySelectionAllowed = false,
  }) : assert(emptySelectionAllowed || selected.length > 0);

  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>>? onSelectionChanged;

  /// Nothing may be chosen yet.
  final bool emptySelectionAllowed;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space4,
        children: [
          for (final s in segments)
            ChoiceChip(
              label: s.label ?? const SizedBox.shrink(),
              avatar: selected.contains(s.value) ? null : s.icon,
              selected: selected.contains(s.value),
              onSelected: onSelectionChanged == null
                  ? null
                  : (_) => onSelectionChanged!({s.value}),
            ),
        ],
      );
}
