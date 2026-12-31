import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';

import 'package:songsetcentral/core/music/arrangement.dart';
import 'package:songsetcentral/core/music/chord.dart';
import 'package:songsetcentral/core/music/spelling.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart'
    show textDialog;
import 'package:songsetcentral/features/songs/data/grips.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/songs/data/song_version_view.dart';
import 'package:songsetcentral/features/songs/data/version_providers.dart';
import 'package:songsetcentral/l10n/app_localizations.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// How far a song can be moved, as in versions and on the server.
const int maxTranspose = maxVersionSteps;

int clampTranspose(int steps) => steps.clamp(-maxTranspose, maxTranspose);

/// The way to the key [n] semitones above the original that is nearest to
/// [from]: a song that is an octave lower stays there in another key.
int nearestSteps(int n, int from) {
  var best = n % 12;
  for (var s = n % 12 - 12 * (maxTranspose ~/ 12 + 1); s <= maxTranspose; s += 12) {
    if (s < -maxTranspose) continue;
    final (now, new_) = ((best - from).abs(), (s - from).abs());
    // As far up as down: up.
    if (new_ < now || new_ == now && s > best) best = s;
  }
  return best;
}

/// "+2", "0", "-3".
String signedSteps(int steps) => steps > 0 ? '+$steps' : '$steps';

/// Whether [key] can be moved.
bool isKey(String? key) => key != null && Chord.tryParse(key) != null;

/// "Kapo 2 · Griffe wie in F"; without a known key only the fret.
String capoText(AppLocalizations l10n, int fret, String? sounding) =>
    isKey(sounding)
        ? '${l10n.viewCapoAt(fret)} · '
            '${l10n.capoShapes(spelled(transposeKey(sounding!, -fret)))}'
        : l10n.viewCapoAt(fret);

/// "3. Bund: Griffe wie in G", for choosing; marked when it is the [original].
String capoLabel(AppLocalizations l10n, int fret, String? sounding,
    {bool original = false}) {
  final text = fret == 0
      ? l10n.viewCapoNone
      : isKey(sounding)
          ? l10n.viewCapoFret(fret, spelled(transposeKey(sounding!, -fret)))
          : l10n.viewCapoAt(fret);
  return original && fret > 0 ? l10n.capoOriginal(text) : text;
}

/// The same beside the sign of a capo: "2 · F-Griffe", "–" without one.
String capoShort(AppLocalizations l10n, int fret, String? sounding) =>
    fret == 0
        ? '–'
        : isKey(sounding)
            ? l10n.capoShort(fret, spelled(transposeKey(sounding!, -fret)))
            : '$fret';

/// The key and the steps from the original one: two ways to say the same, so
/// both are shown and both can be changed.
class KeyChoice extends StatelessWidget {
  const KeyChoice({
    super.key,
    required this.songKey,
    required this.transpose,
    this.version = 0,
    required this.onTranspose,
    this.onSave,
    this.titled = true,
  });

  /// The original key of the song, at 0 steps; null = the song does not say.
  final String? songKey;
  final int transpose;

  /// The steps at which the version lies that is shown; 0 = the original.
  final int version;
  final ValueChanged<int> onTranspose;

  /// Keeps the key as a version of the song.
  final VoidCallback? onSave;

  /// Off where the page is already called so.
  final bool titled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final key = isKey(songKey) ? songKey!.trim() : null;
    // From C upwards, each as the way up from the original key.
    final ways = key == null
        ? const <int>[]
        : ([for (var n = 0; n < 12; n++) n]
          ..sort((a, b) => _pitch(key, a) - _pitch(key, b)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titled)
          Semantics(
            header: true,
            child: Text(l10n.songKeyTitle, style: theme.textTheme.titleSmall),
          ),
        if (key == null)
          Text(
            l10n.songKeyUnknown,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: context.palette.muted),
          )
        else
          DropdownButton<int>(
            key: const ValueKey('key'),
            value: transpose % 12,
            isExpanded: true,
            onChanged: (n) => onTranspose(nearestSteps(n!, transpose)),
            items: [
              for (final n in ways)
                DropdownMenuItem(
                  value: n,
                  child: Text(
                    n == 0
                        ? l10n.songKeyOriginal(spelled(key))
                        : n == transpose % 12
                            ? l10n.songKeyCurrent(spelled(transposeKey(key, n)))
                            : n == version % 12
                                ? l10n.songKeyOfVersion(
                                    spelled(transposeKey(key, n)))
                                : spelled(transposeKey(key, n)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        // Two pairs of buttons that stay whole on a narrow phone.
        Wrap(
          spacing: AppTokens.space20,
          children: [
            _stepper(
              label: l10n.songKeySteps,
              value: signedSteps(transpose),
              down: l10n.a11yTransposeDown,
              up: l10n.a11yTransposeUp,
              by: 1,
            ),
            // Notes for another voice: whole octaves at once.
            _stepper(
              label: l10n.songKeyOctaves,
              down: l10n.notationEditOctaveDown,
              up: l10n.notationEditOctaveUp,
              by: 12,
            ),
          ],
        ),
        if (transpose != version)
          Wrap(
            spacing: AppTokens.space8,
            children: [
              TextButton(
                onPressed: () => onTranspose(version),
                child: Text(l10n.settingsReset),
              ),
              if (onSave != null)
                TextButton.icon(
                  onPressed: onSave,
                  icon: const Icon(LucideIcons.gitBranch, size: 16),
                  label: Text(l10n.songKeySave),
                ),
            ],
          ),
      ],
    );
  }

  Widget _stepper({
    required String label,
    String? value,
    required String down,
    required String up,
    required int by,
  }) {
    Widget button(int by, String name, IconData icon) => IconButton.filledTonal(
          tooltip: name,
          onPressed: clampTranspose(transpose + by) != transpose + by
              ? null
              : () => onTranspose(transpose + by),
          icon: Icon(icon, size: 16),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(-by, down, LucideIcons.minus),
        Flexible(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppTokens.space8),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: label),
                if (value != null)
                  TextSpan(
                    text: ' $value',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
              ]),
            ),
          ),
        ),
        button(by, up, LucideIcons.plus),
      ],
    );
  }

  static int _pitch(String key, int up) =>
      (semitonesBetween('C', key) + up) % 12;
}

/// Where the capo is. The song sounds the same; the chords are shown as they
/// are gripped.
class CapoChoice extends StatelessWidget {
  const CapoChoice({
    super.key,
    required this.capo,
    required this.sounding,
    required this.onCapo,
    this.original = 0,
  });

  final int capo;

  /// Where it was in the original; 0 = the original has none.
  final int original;

  /// The key that is heard; null = not known.
  final String? sounding;
  final ValueChanged<int> onCapo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final easy = capo == 0 && isKey(sounding) ? capoSuggestion(sounding!) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.viewCapo, style: theme.textTheme.titleSmall),
        ),
        DropdownButton<int>(
          key: const ValueKey('capo'),
          value: capo,
          isExpanded: true,
          onChanged: (v) => onCapo(v ?? 0),
          items: [
            DropdownMenuItem(
              value: 0,
              child: Text(l10n.viewCapoNone, overflow: TextOverflow.ellipsis),
            ),
            for (var f = 1; f <= 11; f++)
              DropdownMenuItem(
                value: f,
                child: Text(
                  capoLabel(l10n, f, sounding, original: f == original),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        if (easy != null)
          TextButton.icon(
            icon: const Icon(LucideIcons.music3, size: 15),
            label: Text(l10n.capoSuggested(easy.fret, easy.shape)),
            onPressed: () => onCapo(easy.fret),
          ),
      ],
    );
  }
}

/// [CapoChoice] for the song or version of [request]. A version of a group says
/// where everyone starts; the person may play it otherwise, for themselves.
class SongCapoChoice extends ConsumerWidget {
  const SongCapoChoice({
    super.key,
    required this.request,
    required this.sounding,
  });

  final SongRequest request;
  final String? sounding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final capo = ref.watch(songCapoProvider(request));
    final version = capo.version;
    final shared = version != null && version.workspaceId != null;
    final edit = shared && ref.watch(versionRightsProvider(version)).edit;
    String name(int fret) =>
        fret == 0 ? l10n.viewCapoNone : l10n.viewCapoAt(fret);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CapoChoice(
          capo: capo.fret,
          original: capo.original,
          sounding: sounding,
          onCapo: (fret) => setSongCapo(ref, request, fret),
        ),
        if (version == null && capo.own && capo.usual > 0)
          TextButton(
            onPressed: () => setSongCapo(ref, request, capo.usual),
            child: Text(l10n.capoToOriginal(name(capo.usual))),
          ),
        _Grips(request: request),
        if (shared && capo.own) ...[
          Text(
            l10n.capoOnlyMe(name(capo.usual)),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
          Wrap(
            children: [
              if (edit)
                TextButton.icon(
                  onPressed: () => keepSongCapo(ref, request, capo.fret),
                  icon: const Icon(LucideIcons.users, size: 16),
                  label: Text(l10n.capoForAll),
                ),
              TextButton(
                onPressed: () => setSongCapo(ref, request, capo.usual),
                child: Text(l10n.capoAsVersion),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Sheets from the web are written as they are gripped. Says so, and turns the
/// text into what sounds; what is shown stays the same.
class _Grips extends ConsumerStatefulWidget {
  const _Grips({required this.request});

  final SongRequest request;

  @override
  ConsumerState<_Grips> createState() => _GripsState();
}

class _GripsState extends ConsumerState<_Grips> {
  /// What was done here and the way back. A message at the edge of the screen
  /// would be behind this sheet.
  ({String text, Future<void> Function() back})? _done;

  Future<void> _settle(int fret, {required bool grips}) async {
    final l10n = context.l10n;
    final back =
        await settleGrips(ref, widget.request, fret: fret, grips: grips);
    if (back == null || !mounted) return;
    setState(() => _done = (
          text: grips
              ? l10n.capoGripsDone(l10n.viewCapoAt(fret))
              : l10n.capoSoundsDone(l10n.viewCapoAt(fret)),
          back: back,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_done case final done?) {
      return Semantics(
        liveRegion: true,
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space8,
          children: [
            Text(done.text, style: Theme.of(context).textTheme.bodySmall),
            TextButton(
              onPressed: () async {
                await done.back();
                if (mounted) setState(() => _done = null);
              },
              child: Text(l10n.undo),
            ),
          ],
        ),
      );
    }
    final asked = ref.watch(gripsProvider(widget.request));
    if (asked == null) return const SizedBox.shrink();
    // [likely]: the chords or the text itself say that they are grips.
    final (:fret, :likely) = asked;
    void settle({required bool grips}) => _settle(fret, grips: grips);
    return Padding(
      padding: const EdgeInsets.only(top: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            likely
                ? l10n.capoGripsLikely(l10n.viewCapoAt(fret))
                : l10n.capoGripsHint(l10n.viewCapoAt(fret)),
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: context.palette.muted),
          ),
          Wrap(
            spacing: AppTokens.space8,
            children: [
              if (likely)
                FilledButton.tonal(
                  onPressed: () => settle(grips: true),
                  child: Text(l10n.capoGripsYes),
                )
              else
                OutlinedButton(
                  onPressed: () => settle(grips: true),
                  child: Text(l10n.capoGripsYes),
                ),
              if (likely)
                TextButton(
                  onPressed: () => settle(grips: false),
                  child: Text(l10n.capoGripsNo),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for a name and keeps [song] moved by [steps] as an own version, which
/// is then what the song opens with. False when cancelled.
Future<bool> saveKeyAsVersion(
  BuildContext context,
  WidgetRef ref, {
  required SongVersionView view,
  required int steps,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final repo = ref.read(songRepositoryProvider);
  final Song song = view.song;
  final name = await textDialog(
    context,
    title: l10n.songKeySave,
    label: l10n.versionName,
    initial: isKey(song.songKey)
        ? l10n.songKeyVersionName(
            spelled(transposeKey(song.songKey!, steps)))
        : signedSteps(steps),
    hint: l10n.songKeySaveHint,
  );
  if (name == null) return false;
  final id = await repo.createVersionInKey(
    view.original,
    from: view.version,
    steps: steps,
    name: name,
    capo: ref.read(songCapoProvider(songRequest(song.id))).fret,
  );
  await repo.setActiveVersion(song.id, id);
  messenger.showSnackBar(SnackBar(content: Text(l10n.songKeySaved(name))));
  return true;
}
