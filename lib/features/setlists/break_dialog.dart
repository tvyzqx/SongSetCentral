import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/setlists/data/setlist_repository.dart';
import 'package:songsetcentral/l10n/l10n.dart';

typedef BreakEntry = ({String kind, String label, String? note, int? seconds});

/// Minutes, or minutes and seconds ("1:30"); null when it is neither.
int? parseBreakLength(String text) {
  final m = RegExp(r'^\s*(\d{1,3})(?::([0-5]?\d))?\s*$').firstMatch(text);
  if (m == null) return null;
  return int.parse(m.group(1)!) * 60 + int.parse(m.group(2) ?? '0');
}

String breakLengthText(int? seconds) => seconds == null
    ? ''
    : seconds % 60 == 0
        ? '${seconds ~/ 60}'
        : '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';

IconData breakIcon(SetlistItem item) =>
    item.kind == talkKind ? LucideIcons.mic : LucideIcons.pause;

/// Asks for a break or an announcement; [item] is changed when given. Null
/// when cancelled.
Future<BreakEntry?> breakDialog(BuildContext context, {SetlistItem? item}) =>
    showDialog<BreakEntry>(
      context: context,
      builder: (_) => _BreakDialog(item: item),
    );

class _BreakDialog extends StatefulWidget {
  const _BreakDialog({this.item});

  final SetlistItem? item;

  @override
  State<_BreakDialog> createState() => _BreakDialogState();
}

class _BreakDialogState extends State<_BreakDialog> {
  late String _kind = widget.item?.kind == talkKind ? talkKind : breakKind;
  late final _label = TextEditingController(text: widget.item?.label);
  late final _note = TextEditingController(text: widget.item?.note);
  late final _length = TextEditingController(
      text: breakLengthText(widget.item?.durationSeconds));
  bool _badLength = false;

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    _length.dispose();
    super.dispose();
  }

  String _name(String kind) => kind == talkKind
      ? context.l10n.setlistTalk
      : context.l10n.setlistBreak;

  void _save() {
    final text = _length.text.trim();
    final seconds = text.isEmpty ? null : parseBreakLength(text);
    if (text.isNotEmpty && seconds == null) {
      setState(() => _badLength = true);
      return;
    }
    final label = _label.text.trim();
    final note = _note.text.trim();
    Navigator.pop(context, (
      kind: _kind,
      label: label.isEmpty ? _name(_kind) : label,
      note: note.isEmpty ? null : note,
      seconds: seconds == 0 ? null : seconds,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.item == null ? l10n.setlistAddBreak : _name(_kind)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WrappingChoice<String>(
              segments: [
                for (final (kind, icon) in [
                  (breakKind, LucideIcons.pause),
                  (talkKind, LucideIcons.mic),
                ])
                  ButtonSegment(
                    value: kind,
                    icon: Icon(icon, size: 16),
                    label: Text(_name(kind)),
                  ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: _label,
              decoration: InputDecoration(
                labelText: l10n.setlistBreakName,
                hintText: _name(_kind),
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: _length,
              keyboardType: TextInputType.datetime,
              onChanged: (_) {
                if (_badLength) setState(() => _badLength = false);
              },
              decoration: InputDecoration(
                labelText: l10n.setlistBreakMinutes,
                hintText: '15',
                errorText: _badLength ? l10n.setlistBreakBadLength : null,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            TextField(
              controller: _note,
              minLines: 2,
              maxLines: 6,
              decoration: InputDecoration(labelText: l10n.setlistBreakNote),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.songCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.songSave)),
      ],
    );
  }
}
