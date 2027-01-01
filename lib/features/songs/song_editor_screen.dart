import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/capo.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/widgets/empty_state.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/unsaved_guard.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/widgets/chordpro_editor.dart';
import 'package:songsetcentral/features/songs/widgets/keep_copy_row.dart';
import 'package:songsetcentral/features/songs/widgets/key_capo.dart';
import 'package:songsetcentral/features/songs/widgets/edition_widgets.dart';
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
  int _capo = 0;

  /// The chords in the text are grips with the capo; null = not asked.
  bool? _grips;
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
    _c('bpm').text = song.bpm?.toString() ?? '';
    _c('genre').text = song.genre ?? '';
    _c('language').text = song.language ?? '';
    _c('duration').text =
        song.durationSeconds == null ? '' : (song.durationSeconds! ~/ 60).toString();
    _c('copyright').text = song.copyright ?? '';
    // The capo has its own field here.
    final said = gripsCapoOf(song.bodyChordPro);
    _capo = said > 0 ? said : capoOf(song.bodyChordPro);
    _grips = said > 0 ? true : null;
    _c('body').text = withoutCapo(song.bodyChordPro);
    _difficulty = song.difficulty ?? 0;
    _selectedTags = {...ref.read(songTagIdsProvider(widget.songId))};
    _saved = _state();
  }

  /// Everything that can be changed here, to notice unsaved input.
  String _saved = '';
  String _state() => [
        for (final c in _ctrls.values) c.text,
        _difficulty,
        _capo,
        _grips,
        ...[..._selectedTags]..sort(),
      ].join('\u0000');

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _intOrNull(String key) => int.tryParse(_c(key).text.trim());
  String? _strOrNull(String key) {
    final v = _c(key).text.trim();
    return v.isEmpty ? null : v;
  }

  /// Chooses the capo. Where there was none the chords may be grips: what fits
  /// the key better is suggested.
  void _chooseCapo(Song song, int fret) => setState(() {
        _capo = fret;
        final body = _c('body').text;
        final key = _c('key').text.trim();
        _grips = fret == 0 ||
                capoOf(song.bodyChordPro) > 0 ||
                !body.contains('[')
            ? null
            : _grips ??
                (isKey(key) &&
                    keyFit(body, transposeKey(key, -fret)) > keyFit(body, key));
      });

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final minutes = _intOrNull('duration');
    var key = switch (_strOrNull('key')) {
      final key? => withoutOtherNames(key),
      null => null,
    };
    var body = chordProWithoutOtherNames(_c('body').text);
    if (_capo == 0) {
      body = settleCapo(body);
    } else if (_grips ?? false) {
      final sounding = gripsToSounding(body, _capo, key: key);
      body = sounding.body;
      key = sounding.key;
    } else {
      body = settleCapo('{capo: $_capo}\n${withoutCapoSaid(body)}',
          sounding: true);
    }
    await ref.read(songRepositoryProvider).updateSong(
          widget.songId,
          SongsCompanion(
            title: Value(_c('title').text.trim()),
            artist: Value(_strOrNull('artist')),
            composer: Value(_strOrNull('composer')),
            lyricist: Value(_strOrNull('lyricist')),
            songKey: Value(key),
            bpm: Value(_intOrNull('bpm')),
            genre: Value(_strOrNull('genre')),
            language: Value(_strOrNull('language')),
            durationSeconds: Value(minutes == null ? null : minutes * 60),
            copyright: Value(_strOrNull('copyright')),
            difficulty: Value(_difficulty == 0 ? null : _difficulty),
            bodyChordPro: Value(body),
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
    // The original: what a version changes must never end up in it.
    final songAsync = ref.watch(originalSongProvider(widget.songId));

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
        final page = Scaffold(
          appBar: AppBar(
            title: Text(l10n.songEditTitle),
            actions: [
              TextButton(
            style: headerButtonStyle,
                onPressed: _saving ? null : _save,
                child: HeaderLabel(l10n.songSave),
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
                            child: _field('bpm', l10n.fieldBpm,
                                number: true, icon: LucideIcons.activity),
                          ),
                        ],
                      ),
                      const EditingNames(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: DropdownButtonFormField<int>(
                          key: const ValueKey('song-capo'),
                          initialValue: _capo,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.fieldCapo,
                            helperText: l10n.fieldCapoHint,
                            helperMaxLines: 3,
                          ),
                          items: [
                            for (var f = 0; f <= maxCapo; f++)
                              DropdownMenuItem(
                                value: f,
                                child: Text(
                                  capoLabel(l10n, f, _c('key').text.trim()),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (f) => _chooseCapo(song, f!),
                        ),
                      ),
                      if (_grips case final grips?)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: grips,
                          title: Text(l10n.capoGripsField),
                          subtitle: Text(l10n.capoGripsFieldHint),
                          onChanged: (v) => setState(() => _grips = v),
                        ),
                      Row(
                        children: [
                          Expanded(child: _field('genre', l10n.fieldGenre)),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: _field('duration', l10n.fieldDuration,
                                number: true),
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
                EditionRows(songId: widget.songId),
                KeepCopyRow(songId: widget.songId),
                const SizedBox(height: AppTokens.space16),
                GlassCard(
                  child: ChordProEditor(controller: _c('body')),
                ),
              ],
            ),
          ),
        );
        return UnsavedGuard(
          fields: [..._ctrls.values],
          changed: () => _state() != _saved,
          child: page,
        );
      },
    );
  }

  Widget _field(
    String key,
    String label, {
    bool required = false,
    bool number = false,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        controller: _c(key),
        keyboardType: number ? TextInputType.number : null,
        decoration: InputDecoration(
          labelText: label,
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
              onPressed: () async {
                final id = await createTagDialog(context, ref);
                if (id != null) onChanged({...selected, id});
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Asks for a name and makes a tag; its id, or null.
Future<String?> createTagDialog(BuildContext context, WidgetRef ref) async {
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
          child: HeaderLabel(l10n.songSave),
        ),
      ],
    ),
  );
  if (label == null || label.isEmpty) return null;
  return ref.read(songRepositoryProvider).createTag(label);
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
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '${context.l10n.a11yDifficulty} $i',
                onPressed: () => onChanged(i == value ? 0 : i),
                icon: Icon(
                  LucideIcons.star,
                  size: 20,
                  color: i <= value
                      ? Theme.of(context).colorScheme.tertiary
                      : Theme.of(context).disabledColor,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
