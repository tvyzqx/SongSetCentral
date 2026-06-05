import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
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
    _c('body').text = song.bodyChordPro;
    _difficulty = song.difficulty ?? 0;
  }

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

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final minutes = _intOrNull('duration');
    await ref.read(songRepositoryProvider).updateSong(
          widget.songId,
          SongsCompanion(
            title: Value(_c('title').text.trim()),
            artist: Value(_strOrNull('artist')),
            composer: Value(_strOrNull('composer')),
            lyricist: Value(_strOrNull('lyricist')),
            songKey: Value(_strOrNull('key')),
            bpm: Value(_intOrNull('bpm')),
            genre: Value(_strOrNull('genre')),
            language: Value(_strOrNull('language')),
            durationSeconds: Value(minutes == null ? null : minutes * 60),
            copyright: Value(_strOrNull('copyright')),
            difficulty: Value(_difficulty == 0 ? null : _difficulty),
            bodyChordPro: Value(_c('body').text),
          ),
        );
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
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.songBody,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      TextFormField(
                        controller: _c('body'),
                        maxLines: null,
                        minLines: 10,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          height: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.songBodyHint,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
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
