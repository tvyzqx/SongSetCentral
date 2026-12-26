# SoundFonts (per-part playback)

Per-part playback ("hear my part") synthesises notes with a pure-Dart General
MIDI SoundFont synth (`dart_melty_soundfont`) and plays the result through
SoLoud. To produce sound, a General-MIDI **`.sf2`** file must be present here:

```
assets/soundfonts/general.sf2
```

The synth path (schedule → render → WAV → SoLoud) is verified; the only thing
not committed is the SoundFont binary itself, because the choice is a
licence + app-size decision:

- If `general.sf2` is **present**, it is bundled and playback works on device.
- If it is **absent**, the app uses its own simple tones
  (`lib/core/audio/tone_synth.dart`): clear pitches and rhythm, no licence and
  no download. That is how the app is shipped.

## Recommended SoundFont

**GeneralUser GS** by S. Christian Collins — the de-facto small GM bank
(~31 MB, 261 instruments + drum kits). Its licence explicitly permits
redistribution, including inside commercial software, royalty-free, as long as
the licence text is included.

1. Download `GeneralUser GS` (e.g. from https://schristiancollins.com/generaluser.php).
2. Save the `.sf2` as `assets/soundfonts/general.sf2`.
3. Save its licence text as `assets/soundfonts/LICENSE.txt` (the app surfaces it
   via Settings → Open-source licences; see
   `lib/core/licenses/third_party_licenses.dart`).

A smaller piano-only `.sf2` (a few MB) also works well for vocal practice — just
keep the file name `general.sf2` (or change `kSoundfontAsset` in
`lib/core/audio/soundfont_song_player.dart`) and bundle its licence.

The whole `assets/soundfonts/` directory is declared in `pubspec.yaml`, so any
`.sf2` you drop here is bundled automatically — no further wiring needed.
