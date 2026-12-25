import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_editor.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Create/edit form for a song: metadata + ChordPro body.
class SongEditorScreen extends ConsumerStatefulWidget {
  const SongEditorScreen({super.key, required this.songId});

  final String songId;

  @override
  ConsumerState<SongEditorScreen> createState() => _SongEditorScreenState();
}

class _SongEditorScreenState extends ConsumerState<SongEditorScreen> {
  final _form = GlobalKey<FormState>();
  final _ctrls = <String, TextEditingController>{};
  int _difficulty = 0;
  Set<String> _selectedTags = {};
  bool _initialized = false;
  bool _saving = false;

  TextEditingController _c(String key) =>
      _ctrls.putIfAbsent(key, () => TextEditingController());

  void _hydrate(Song song) {
    if (_initialized) return;
    _initialized = true;
    _c('title').text = song.title;
    _c('artist').text = song.artist ?? '';
    _c('composer').text = song.composer ?? '';
    _c('lyricist').text = song.lyricist ?? '';
    _c('key').text = song.songKey ?? '';
    _c('capo').text = song.capo?.toString() ?? '';
    _c('bpm').text = song.bpm?.toString() ?? '';
    _c('genre').text = song.genre ?? '';
    _c('language').text = song.language ?? '';
    _c('duration').text =
        song.durationSeconds == null ? '' : _fmtDuration(song.durationSeconds!);
    _c('copyright').text = song.copyright ?? '';
    _c('body').text = song.bodyChordPro;
    _difficulty = song.difficulty ?? 0;
    _selectedTags = {...ref.read(songTagIdsProvider(widget.songId))};
  }

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _intOrNull(String key) => int.tryParse(_c(key).text.trim());

  /// Formats a stored second-count as `m:ss` (e.g. 210 -> "3:30").
  static String _fmtDuration(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Parses `m:ss`, `mm:ss` or a bare minute count into seconds. Returns null
  /// when the field is empty or unparseable.
  static int? _parseDuration(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (text.contains(':')) {
      final parts = text.split(':');
      final m = int.tryParse(parts[0].trim());
      final s = int.tryParse(parts[1].trim());
      if (m == null || s == null) return null;
      return m * 60 + s;
    }
    // No colon: keep the legacy meaning — a bare number is minutes.
    final m = int.tryParse(text);
    return m == null ? null : m * 60;
  }
  String? _strOrNull(String key) {
    final v = _c(key).text.trim();
    return v.isEmpty ? null : v;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final durationSeconds = _parseDuration(_c('duration').text);
    await ref.read(songRepositoryProvider).updateSong(
          widget.songId,
          SongsCompanion(
            title: Value(_c('title').text.trim()),
            artist: Value(_strOrNull('artist')),
            composer: Value(_strOrNull('composer')),
            lyricist: Value(_strOrNull('lyricist')),
            songKey: Value(_strOrNull('key')),
            capo: Value(_intOrNull('capo')),
            bpm: Value(_intOrNull('bpm')),
            genre: Value(_strOrNull('genre')),
            language: Value(_strOrNull('language')),
            durationSeconds: Value(durationSeconds),
            copyright: Value(_strOrNull('copyright')),
            difficulty: Value(_difficulty == 0 ? null : _difficulty),
            bodyChordPro: Value(_c('body').text),
          ),
        );
    await ref
        .read(songRepositoryProvider)
        .setSongTags(widget.songId, _selectedTags);
    if (mounted) {
      setState(() => _saving = false);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songAsync = ref.watch(songProvider(widget.songId));

    return songAsync.when(
      loading: () => const Scaffold(body: LoadingState()),
      error: (_, _) => const Scaffold(body: ErrorState()),
      data: (song) {
        if (song == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.songUntitled)),
          );
        }
        _hydrate(song);
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.songEditTitle),
            actions: [
              TextButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.songSave),
              ),
            ],
          ),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.space16,
                AppTokens.space8,
                AppTokens.space16,
                96,
              ),
              children: [
                GlassCard(
                  child: Column(
                    children: [
                      _field('title', l10n.fieldTitle,
                          required: true, icon: LucideIcons.music),
                      _field('artist', l10n.fieldArtist, icon: LucideIcons.user),
                      Row(
                        children: [
                          Expanded(
                            child: _field('composer', l10n.fieldComposer),
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: _field('lyricist', l10n.fieldLyricist),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                GlassCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _field('key', l10n.fieldKey,
                                icon: LucideIcons.music2),
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: _field('capo', l10n.songCapo,
                                number: true, icon: LucideIcons.minus),
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: _field('bpm', l10n.fieldBpm,
                                number: true, icon: LucideIcons.activity),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(child: _field('genre', l10n.fieldGenre)),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: _field('duration', l10n.fieldDuration,
                                duration: true, hint: 'm:ss'),
                          ),
                        ],
                      ),
                      _field('language', l10n.fieldLanguage),
                      const SizedBox(height: AppTokens.space12),
                      _DifficultyPicker(
                        value: _difficulty,
                        label: l10n.fieldDifficulty,
                        onChanged: (v) => setState(() => _difficulty = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                GlassCard(
                  child: _TagsEditor(
                    selected: _selectedTags,
                    onChanged: (s) => setState(() => _selectedTags = s),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                GlassCard(
                  child: ChordProEditor(controller: _c('body')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    bool number = false,
    bool duration = false,
    String? hint,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: _c(key),
        keyboardType: duration
            ? const TextInputType.numberWithOptions(decimal: true)
            : number
                ? TextInputType.number
                : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: icon == null ? null : Icon(icon, size: 18),
        ),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? '⚠' : null
            : null,
      ),
    );
  }
}

class _TagsEditor extends ConsumerWidget {
  const _TagsEditor({required this.selected, required this.onChanged});

  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tags = ref.watch(tagsStreamProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tagsLabel,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final tag in tags)
              FilterChip(
                label: Text(tag.label),
                selected: selected.contains(tag.id),
                onSelected: (isSel) {
                  final next = {...selected};
                  isSel ? next.add(tag.id) : next.remove(tag.id);
                  onChanged(next);
                },
              ),
            ActionChip(
              avatar: const Icon(LucideIcons.plus, size: 16),
              label: Text(l10n.tagNew),
              onPressed: () => _createTag(context, ref),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _createTag(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final l10n = context.l10n;
    final label = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.tagNew),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(labelText: l10n.tagName),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (label == null || label.isEmpty) return;
    final id = await ref.read(songRepositoryProvider).createTag(label);
    onChanged({...selected, id});
  }
}

class _DifficultyPicker extends StatelessWidget {
  const _DifficultyPicker({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final int value;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        const Spacer(),
        for (var i = 1; i <= 5; i++)
          IconButton(
            tooltip: context.l10n.a11yDifficulty,
            visualDensity: VisualDensity.compact,
            onPressed: () => onChanged(i == value ? 0 : i),
            icon: Icon(
              i <= value ? LucideIcons.star : LucideIcons.star,
              size: 20,
              color: i <= value
                  ? Theme.of(context).colorScheme.tertiary
                  : Theme.of(context).disabledColor,
            ),
          ),
      ],
    );
  }
}
