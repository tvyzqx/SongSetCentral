# SongSetCentral — Master Project Plan & Progress Tracker

> **Living document.** This is the single source of truth for the build. Update the
> checkboxes and the "Current Status" section at the end of every working session so
> any future session can resume without context loss.
>
> Legend: `[ ]` todo · `[~]` in progress · `[x]` done · `[!]` blocked

---

## 1. Vision

SongSetCentral is the all-in-one platform for musicians, bands and choirs. It unifies
songbook, practice assistant, band/choir management, communication and event
organization into one app that accompanies a piece of music through its full lifecycle:

**receive → practice → collaborate → rehearse → perform → reflect**

Target users: bands, choirs, music associations, worship teams, music schools, solo
artists, ensembles, orchestras, project groups.

We are **not** building an MVP. We build the full feature set, structured cleanly so it
can be implemented across many sessions.

---

## 2. Tech Stack & Architecture (locked-in)

Mirrors the proven stack of the sibling app `packalong` (same monorepo).

| Concern | Choice |
|---|---|
| Framework | Flutter 3.41.x / Dart 3.11.x |
| State management | `flutter_riverpod` ^3 |
| Routing | `go_router` ^17 |
| Local DB (offline-first) | `drift` (SQLite) + `SyncColumns` mixin |
| Multi-user sync | own server on PocketBase (`tvyzqx/songsetcentral-server`), replaces Supabase since 2026-12-25 |
| Single-user sync | WebDAV + Files app / Storage Access Framework |
| Localization | Flutter `gen-l10n` via ARB (`de`, `en`) |
| Typography | `google_fonts` |
| Icons | `lucide_icons` + Material |
| Animation | `flutter_animate` |
| Charts | `fl_chart` |
| AI | Anthropic Claude API (server-proxied) |

**Architecture: feature-first.**

```
lib/
  main.dart
  app.dart
  core/            # cross-cutting: theme, tokens, routing, models, widgets, supabase, locale, ai, audio
  db/              # drift database + tables (offline-first, sync columns)
  features/<name>/ # one folder per domain feature (screens, providers, repos, widgets)
  l10n/arb/        # localization sources
```

**Principles**
- Offline-first: every read/write hits local drift first; sync reconciles in background.
- Each table carries `SyncColumns` (origin, userId, timestamps, dirty, deleted).
- **Canonical music model is evolving** from ChordPro-only to **`SongScore`** — a
  note-level superset of MusicXML + Guitar Pro that preserves real notation so a
  song can be shown as chords *and* as sheet music. ChordPro/tab/MIDI become
  *derived projections*. See §5A. (ChordPro stays the lightweight path for
  chord-only songs and remains a lossless chord-sheet projection.)
- Repositories wrap drift; Riverpod providers expose state; screens stay thin.
- Design system first: never hardcode colors/spacing — use `AppColors`/`AppTokens`.

---

## 3. Design Direction — "Spotlight"

Modern, music-forward, premium. Dark-first (musicians live on stage and in dim rooms),
with a polished light mode. Glassmorphism, expressive large type, fluid micro-interactions,
waveform/equalizer motifs, gradient accents that evoke stage lighting.

**Proposed brand palette** (refine in `core/theme.dart`):

- Base (dark): midnight `#0B0B16` → surface `#15151F`
- Primary: electric violet `#7C5CFF`
- Accent: cyan `#33E1ED` (gradient violet→cyan = "stage light")
- Secondary accent: magenta `#FF5CA8` (energy/highlights, practice streaks)
- Success `#3BC39E` · Warning `#F0B85B` · Danger `#F07B8A`

Signature UI elements:
- Glass cards over a subtle animated gradient background.
- Gradient text for titles (violet→cyan).
- "Stage Mode": true-black OLED theme, huge type, high contrast.
- Waveform + chord-diagram visual language throughout.

> Brand colors are intentionally easy to swap — confirm/redirect with the user early.

---

## 4. Feature Improvements Beyond the Spec (our additions)

These extend the original idea and are folded into the phases below:

1. **Built-in Tuner** (chromatic + instrument presets) and **Metronome** (accents,
   polyrhythm, subdivisions, tap-tempo, setlist-linked tempos).
2. **Practice gamification**: streaks, XP, levels, badges, weekly goals, optional
   workspace leaderboards.
3. **Smart Setlist Builder**: analyze key flow (circle of fifths), energy/tempo curve,
   total duration with changeover buffers; flag awkward key jumps; encore pool.
4. **Real-time page-sync ("Follow the Leader")**: one performer scrolls, the whole band's
   devices follow live during a gig.
5. **Real-time collaborative song editing** (Google-Docs-style for chord sheets).
6. **Advanced audio practice**: tempo/pitch-independent slow-down (time-stretch), A/B
   loop, count-in, EQ, AI stem separation ("mute my part" / "solo my part").
7. **Transpose/Capo engine**: per-instrument transposition, smart capo suggestions,
   Nashville Number System view.
8. **AI suite (Claude)**: audio→chords, sheet-photo OCR→ChordPro, transposition,
   leadsheet generation, harmony/2nd-voice generation, setlist analysis, auto practice
   plans, "explain this progression".
9. **Availability polling** (Doodle-style) for rehearsals + RSVP for events.
10. **Calendar integration**: ICS export/subscribe, system calendar, Google Calendar.
11. **Home-screen widgets**: next event, today's practice, current streak.
12. **Accessibility**: dyslexia-friendly font option, large-text stage mode, high
    contrast, full screen-reader support.
13. **Cross-device handoff** + QR/link workspace join.
14. **Professional PDF/print export** (multi-column chord sheets, setlist run sheets).
15. **Backup/restore** + selectable sync backend (local-only / own cloud / shared workspace).

---

## 5. Domain / Data Model (drift tables)

Each table includes `SyncColumns`. Core entities:

**Songs domain**
- `songs` — metadata (title, artist, composer, lyricist, copyright, language, key, bpm,
  genre, difficulty, duration, tags), canonical ChordPro body.
- `song_versions` — versioning (original, acoustic, choir, band, christmas…); diffable.
- `song_sections` — structured sections (intro, verse, chorus…) with order + repeats.
- `song_attachments` — pdf/audio/midi/video/image/leadsheet/link blobs (file refs).
- `song_voices` — choir voices (SATB+) each with own notes/audio/exercises.
- `song_comments` — inline discussion anchored to sections/lines.
- `tags`, `song_tags`.

**Practice domain**
- `practice_sessions` — per-song, duration, tempo, mode, score.
- `practice_stats` — aggregates per song/instrument; mastery level.
- `practice_plans` / `practice_plan_items` — generated training plans.
- `practice_goals`, `achievements`, `streaks` (gamification).
- `loop_markers` — saved A/B loops & smart-loop hot spots.

**Collaboration domain**
- `workspaces` (band/choir/ensemble) — the org unit.
- `workspace_members` — membership + role.
- `roles` / permissions (admin, leader, editor, member, guest).
- `chat_channels`, `chat_messages` (group chat, event chat, song discussion).
- `notifications`.

**Events & rehearsals**
- `events` — date/time/location, meeting point, contact, logistics (clothing,
  equipment, travel, parking, catering).
- `event_rsvps` — yes/maybe/no.
- `setlists`, `setlist_items` (ordered, with timing).
- `event_documents`.
- `rehearsals` — agenda, song selection, goals.
- `rehearsal_notes`, `tasks` (assignable to-dos).
- `availability_polls`, `availability_responses`.

**Sync/infra**
- `sync_state`, `outbox` (pending mutations), `attachments_cache`.

---

## 5A. Canonical Music Model — `SongScore` (design, not yet built)

> **Status:** approved concept (2026-06-07). Plan only — no code yet.
> **Why:** ChordPro is lossless for *chords-over-lyrics* but cannot represent real
> notation (pitches, rhythms, staves). Flute players, choirs and ensembles need to
> *read notes*. The existing MusicXML import flattens scores to chord symbols +
> lyrics (engraving discarded) and MIDI/Guitar-Pro import keep almost nothing — so
> a true notation view is impossible on the current store. Decision: introduce one
> rich canonical model and make every other format a projection of it.

### Goal
One internal model that is a **superset of MusicXML *and* Guitar Pro**, so we can:
- show a song as **notation** *and* as a **chord sheet** *and* as **tab** (all
  derived from the same source — pick the view, not the file);
- **toggle instruments / voices** on and off (one part = one instrument or voice);
- **export** back to **MusicXML without musical data loss** (open W3C format).
  **Guitar Pro export was dropped** (2026-06-08) — writing Arobas' proprietary
  container is legally too sensitive for the project owner. Guitar Pro **import**
  for interoperability stays; we just never *write* `.gp`.
- **enter & edit notation in-app** (not just import) — see "In-app editor" below.

### Flexibility principle — one song, many lenses
The same song serves different people and contexts simultaneously: a flutist reads
**notation** in a recital but only needs **chord symbols** in a band; a guitarist
plays **tab** and also sings a **choir voice**. So:
- the **view is chosen per part, per user, at runtime** (notation / tab / chord
  symbols / lyrics-only) and can be remembered as a per-user/per-part preference —
  it is *not* a property baked into the song;
- rendering is **lazy / on demand** — only the selected part(s) and view render;
  the whole multi-part score never has to be engraved at once;
- contexts (band / choir / solo) are just saved part-visibility + view sets over
  the one `SongScore`.

### Lossless round-trip strategy
Import is from *both* formats; **export is MusicXML-only** (GP export dropped, see
Goal). For the export we still keep the same model, so nothing musical is lost:
- **Musically lossless** — every note, rhythm, lyric, technique, dynamic, tuning,
  chord symbol and structural marker is modelled, so nothing musical is lost on
  MusicXML export (and is preserved for the GP files we *read*).
- **Byte-faithful for MusicXML** via a per-element **`nativeExt`** passthrough bag
  (opaque attrs keyed by source format). On MusicXML export we replay the MusicXML
  `nativeExt` → effectively lossless. (GP `nativeExt` is still captured on import
  for fidelity in the in-app views, just never written back out.)

### Model (in-memory; serialized as one JSON `scoreDoc` per arrangement)
```
SongScore
  schemaVersion, work{ title, composer, lyricist, copyright }
  global            # shared timeline: ordered changes of
    tempoMap[], timeSignatures[], keySignatures[],
    sections[]      # rehearsal marks / verse / chorus …
    repeats[]       # barlines, voltas, segno/coda/D.C./D.S.
  parts[]           # ← the toggle axis
  nativeExt

Part
  id, name, abbreviation
  kind: instrument | voice                 # voice ⇒ choir (SATB+)
  instrument{ midiProgram, soundId }
  transposeSemitones, clefs[], staffCount
  fretted?{ tuning[], stringCount, capo }  # present ⇒ tab is renderable
  parentId?                                # divisi (Bass 1/2) — carries over
  defaultVisible, color, position, nativeExt

Measure (per part, index-aligned to global timeline)
  index, attributes{ clef?, key?, time?, tempo? }   # only on change
  voices[]          # polyphony (MusicXML voices / GP voices)
  directions[]      # dynamics, tempo text, markers
  nativeExt

Voice → events[]
Event
  type: note | rest | chord
  duration{ base: whole…1/1024, dots, tuplet{n,m} }
  pitches[]?{ step, alter, octave }        # MusicXML side
  fretting[]?{ string, fret, ghost, dead } # Guitar Pro side
  tie{start,stop}?, slur?, grace?
  lyrics[]?{ verse, syllable, syllabic }
  techniques[]?  # bend{points}, slide, hammerOn, pullOff, palmMute,
                 # vibrato, tap, harmonic, …  (mostly GP)
  articulations[]?, dynamics?
  nativeExt

Harmony{ measureIndex, beat, root, kind, bass, degrees }  # chord symbols
```
Both formats share the **measure / voice / duration** backbone; MusicXML
contributes `pitches`/`lyrics`/`directions`, Guitar Pro contributes
`fretted`/`fretting`/`techniques`/`tuning`. `Harmony` exists in both and powers
the chord view.

### View profiles (the UI's "lenses" — nothing extra stored)
All render from the one `SongScore`; the user picks a profile per part/context.
An instrument part can carry **both** `pitches` and `fretting` on its events
(Guitar Pro tracks do), so the *same* part renders as staff, tab, or both —
the view is a choice, not a separate copy.
- **Chords (ChordPro)** — `Harmony` + `lyrics` + `sections`, reusing the existing
  ChordPro renderer. **Must support inline tab passages**: where a section/part
  carries `fretting` (e.g. a guitar solo), the chord sheet renders that passage as
  a **tab block at the right spot** (the engine already round-trips `{sot}…{eot}`
  tab blocks — the projection emits one wherever fret data exists). So a player
  reads chords for the song and real tab exactly for the solo.
- **Guitar / Guitar-Pro style** — combined **standard notation *over* tab** for one
  fretted part (the familiar GP layout), engraved by Verovio from `pitches` +
  `fretting`. Tab-only is the same profile with the staff hidden.
- **Classical staff** — pure standard notation for singers / classical players
  (clefs, multiple voices, lyrics), engraved by Verovio from `pitches`.
- **MIDI** — from `pitches` + `tempoMap` (reuses `core/music/midi_export.dart`);
  also powers **per-part playback** ("hear/solo/mute my part" — feeds the Phase-6
  choir mixes).
- **Audio / PDF** — stay as opaque `song_attachments`. PDF export honours the
  selected part(s) + profile, so a singer can print just their part.

### Visibility & part isolation
- `Part.defaultVisible` + **runtime per-part show/hide**; choir voices are
  `kind: voice` parts, divisi via `parentId` (existing logic carries over).
- Isolation flows through **practice *and* Stage/performance modes**, not just the
  library/editor: a tenor hides every other part to **practise and perform from
  only his line**, optionally with per-part playback to hear it.
- A saved set of "visible parts + view profile" = a **context preset**
  (band / choir / solo / "my part"), switchable in one tap.

### Storage impact (when built — schema change + migration)
- `songs` — keep; `bodyChordPro` retained as the lightweight chord-only path.
- `song_arrangements` (evolve `song_versions`) — add `scoreDoc` (serialized
  `SongScore`), `format`, `scoreSchemaVersion`; keep key/bpm/active.
- `song_parts` (new) — denormalized per-part rows mirroring `parts[]` for fast
  listing/toggling without parsing the whole doc; **`song_voices` is absorbed
  into this** (`kind: voice`, `parentId` divisi unchanged).
- **Migration** — every existing song becomes a degenerate `SongScore`: one
  "Chords" part with `Harmony` + `lyrics` parsed from its `bodyChordPro` (lossless
  for what those songs actually are).

### In-app notation editor (not just import) — staged
Verovio is a **renderer, not an editor**: you don't draw on the engraved SVG.
The proven pattern (e.g. MEI-Friend) is **edit the `SongScore` model → Verovio
re-renders** (fast enough for live editing), with **selection/hit-testing via the
stable element IDs Verovio writes into the SVG** (clicked SVG element → model
event). So the same canonical model that powers import/export also backs editing —
no separate notation app needed.

**Staged delivery (decided):**
- **Stage 1 — structured entry (MVP).** Palette-driven, like today's tab builder
  but for notes: pick a duration, set pitch by click / on-screen keyboard / step
  buttons, manage measures & voices; click an existing note (via SVG id) to select
  and edit. Verovio re-renders after each model mutation. Covers all input kinds
  below.
- **Stage 2 — WYSIWYG (later).** Drag-on-staff placement, direct manipulation.
  Built on the *same* model/architecture, so Stage 1 is not throwaway.

**Editor input scope (all required, not all at once):** single voice /
melody (voice & flute, with lyrics), multi-voice / choir (SATB + divisi via
`song_parts`), tablature (string/fret + techniques), and chord symbols over
notation (also feeds the chord view). Which surface a user edits/sees follows the
*one song, many lenses* principle above — render only the part(s)/view in use.

### Main engineering risk
**Verovio in Flutter**, now doubly load-bearing (display **and** the editor's
render-on-edit loop + SVG-id hit-testing). Verovio is C++→WASM. Web: JS interop
with `verovio.js`. Native (iOS/Android/desktop): a WASM runtime, a platform
channel to the C++ toolkit, or pre-render to SVG and display via `flutter_svg`.
The prototype must prove **both** a re-render-fast-enough edit loop **and** that
SVG element IDs round-trip to model elements for click selection — before the
schema is frozen.

### Implementation phasing (future sessions)
- [x] `SongScore` Dart model + JSON codec (pure, fully unit-tested) —
      `core/music/song_score.dart` (+`song_score_test.dart`, 14 tests)
- [~] Importers → `SongScore`: **MusicXML ✅** (`core/music/musicxml_score.dart`,
      keeps notes/voices/chords/ties/tuplets/lyrics/clefs/transpose + global
      key/time/tempo + harmony; 13 tests) · **Guitar Pro ✅ for `.gp` (GP7/8 GPIF
      zip)** (`core/music/guitarpro.dart`: tracks/tuning/capo, bars→voices→beats→
      notes with fret + tuning-derived pitch, rhythms/ties, master time/key/tempo;
      12 tests). Legacy `.gp3/4/5` binary + GP6 `.gpx` (BCFZ) detected but **deferred**
      (need real sample files / binary readers).
- [x] Exporter `SongScore →` MusicXML (with `nativeExt` replay) **✅**
      (`core/music/song_score_export_musicxml.dart`: identification/encoding, MIDI
      instruments, `<transpose>`, `<harmony>` chord symbols, directions/tempo,
      per-note articulations/techniques/dynamics, tab `<technical>` string/fret,
      repeat barlines, `nativeExt['musicxml']` raw-fragment replay; round-trips
      through the importer; 7 tests). UI: "Export MusicXML" in the song overflow
      menu (`song_score_export.dart`). **GP export dropped 2026-06-08** (proprietary-
      container write is legally too sensitive; GP import stays).
- [~] Storage: **`scoreDoc` on songs + versions ✅** + **`song_parts` mirror table
      ✅** (schema v3, incremental `addColumn`/`createTable` migration; build_runner
      ran). `SongRepository.saveSongScore`/`loadSongScore`/`watchSongParts` + a pure
      `song_score_parts.dart` mapper (12 tests). `song_voices` still coexists for the
      live choir-voices feature; folding it into `song_parts` + the lazy
      `bodyChordPro`→`SongScore` migration on read are the remaining bits.
- [~] Derived projections: **ChordPro ✅ (with inline tab passages for solos)** +
      **per-part tab ✅** from `SongScore` (`core/music/song_score_projection.dart`:
      `songScoreToChordPro` — header + chords-over-lyrics by beat + section labels,
      instrumental/solo sections of a fretted part render as `{sot}` tab blocks;
      `songScorePartToTab`; reuses `tab.dart` + `NoteDuration.quarterLength`; 12
      tests). **MIDI ✅** (`core/music/song_score_midi.dart`: `songScoreToMidi` —
      real pitches + durations, format-1 SMF, conductor track + one track per
      visible part, per-part transpose, percussion→ch9; 6 tests).
- [~] View profiles: Chords · Tab · Staff — selectable lens **✅** + per-part
      visibility toggle **✅** in the new Score tab (`features/songs/widgets/
      notation_view.dart`). Per-part *simultaneous* lenses + saved presets remain.
- [x] Verovio WASM integration: lazy per-part render surface **+ SVG-id hit-testing**
      — **render feed + id mapping ✅** (`core/music/song_score_musicxml.dart`) **plus
      the on-screen render surface ✅** (`core/notation/verovio_view.dart` + io/web
      impls + `assets/verovio/`): native (iOS/Android/macOS/Windows) hosts the
      Verovio WASM toolkit in `flutter_inappwebview` served from a loopback origin;
      web uses direct JS-interop. Tap→SVG-id→`parseScoreElementId`→model event is
      wired through the bridge into the Score tab. **The core risk — does Verovio
      pass the MusicXML `<note id>` through to the SVG `g`-element id? — is now
      PROVEN ✅ (session 20):** rendering the exact app feed (`songScoreToMusicXml`,
      incl. a chord + rest) through the *bundled* Verovio WASM yields SVG ids that
      all match `scoreElementId` (chord members keep the `_n` suffix
      `parseScoreElementId` tolerates), so tap-selection AND the editor address
      contract hold. The full *interactive* on-device walkthrough (file-dialog
      import + in-webview note tapping + lens/preset/editor + screenshots) needs
      the user's `/run`/`/verify` — it isn't automatable here (macOS Accessibility
      is permission-gated; the live webview can't be driven headlessly).
- [~] Per-part view preference + context presets (band/choir/solo/"my part") **✅**
      — persisted per song (`features/songs/data/song_view.dart` +
      `song_view_provider.dart`, shared_preferences): visible-parts selection + lens
      + named presets, with a preset bar in the Score tab (apply/save/delete/"All
      parts"). Per-*user* sync is later.
- [~] Part isolation wired into **Stage/performance** **✅** (Stage performs only
      the visible parts via `songScoreToChordPro` when a `SongScore` + a hiding
      selection exist; the practice-session screen has no notation surface).
      **Per-part playback ("hear/solo my part") ✅ (session 20):** pure
      `core/audio/playback_schedule.dart` flattens the visible parts into an
      absolute-time note list (tempo map + practice `tempoFactor` + transpose +
      percussion→ch9; 12 tests); engine-agnostic `SongPlayer` abstraction with a
      `SoundfontSongPlayer` (dart_melty_soundfont renders offline in an isolate →
      `wav.dart` → flutter_soloud; synth output verified audible against a real GM
      SoundFont). Score-tab Play/Stop + tempo (0.5–1.5×) drive off the live
      SongView visibility, so soloing a voice shows AND sounds only that line. The
      GM `.sf2` is a documented drop-in (`assets/soundfonts/`, graceful when
      absent, conditional licence registration). Remaining: part/profile-aware PDF
      export; dynamics-aware velocity; ship/choose the bundled SoundFont binary.
- [~] **Stage-1 structured notation editor** **✅ (melody MVP)** — pure immutable
      edit ops (`core/music/song_score_edit.dart`: transpose/setPitches/
      setDuration/toggleRest/delete/insert/append/appendMeasure/blankScore +
      `pitchFromMidi`; addressed by the same `ScoreAddress` the SVG-id hit-testing
      decodes; 14 tests) + a palette editor screen (`notation_editor_screen.dart`,
      route `/songs/:id/notation-edit`, entry from the Score tab): tap a note →
      select → edit duration/pitch/octave/rest/delete, add notes/rests/measures,
      Verovio re-renders, Save → `saveSongScore`. Remaining: multi-voice/SATB &
      tab/chord-symbol entry on the same model.
- [ ] Stage-2 WYSIWYG editing (later, same model)

### Open risks & later decisions
1. **Real-time collaboration on a `scoreDoc` blob.** The planned collaborative
   editing (Phase 2/8) is hard on one big JSON document (conflict resolution).
   Plan: start with **last-write-wins per arrangement** (whole-doc), move to a
   structured/CRDT merge later. Don't promise live co-editing of notation until
   that exists.
2. **Notation paging / auto-scroll in Stage Mode.** Today's auto-scroll is
   px/BPM over ChordPro *text*. Rendered notation SVGs need their own line-break /
   page-turn / foot-pedal logic (a separate render+scroll surface from the text
   view).
3. **Verovio license = LGPLv3** (see legal note below) — drives *how* we link it
   (runtime-loaded WASM, unmodified) so the app itself stays unaffected. Decide
   before integrating.
4. **Accessibility of the notation view.** Engraved SVG is invisible to screen
   readers (like our fl_chart canvases). Provide a spoken summary / note-name
   read-out mode, consistent with the existing a11y track.

### Legal / licensing assessment (not legal advice — engineering view)
Overall: **the direction is viable; no blocker found.** Notes per component:
- **Verovio — LGPLv3.** Usable in a closed-source app *if* we use it **unmodified**
  and **dynamically** (here: a runtime-loaded **WASM** module). That keeps our own
  code unaffected and sidesteps the classic LGPL-on-iOS static-linking problem
  (the WASM blob is replaceable). Any *fix to Verovio itself* must be published
  under LGPLv3. We must ship its license text + attribution. Verovio's bundled
  music fonts (Leipzig/Bravura, SIL OFL) are fine to redistribute.
- **MusicXML — open (W3C Community Final Specification Agreement).** Free to
  implement import/export; no licensing restriction.
- **ChordPro — open format.** No issue.
- **Guitar Pro (.gp3/4/5/.gpx/.gp) — proprietary, no official spec.** The format
  itself isn't copyrightable, and reverse-engineering **for interoperability** is
  generally permitted (EU Software Directive 2009/24 Art. 6; US has interop
  exceptions) — TuxGuitar (LGPL) is the long-standing precedent for exactly this.
  **Constraints:** (a) **don't copy TuxGuitar/other GPL code** into our (closed)
  app — implement from format knowledge or use a license-compatible lib; (b)
  **"Guitar Pro" is a trademark of Arobas Music** — use it only nominatively
  ("imports Guitar Pro files"), never as our feature/brand name or in a way
  implying endorsement; (c) we only **read** the *container* (GP **export was
  dropped 2026-06-08** as too sensitive — we never *write* `.gp`), and we don't
  bundle any Arobas software/assets.
- **User-supplied song content (the biggest real-world exposure).** Songs, sheet
  music, recordings users import are usually **third-party copyrighted works**.
  The app is a neutral tool (like a DAW/notation editor), so private use is the
  user's responsibility — but **sharing/sync/workspace distribution** of
  copyrighted material is a user-side infringement risk. Mitigate with **Terms /
  AUP** putting content responsibility on the user, and keep sharing scoped to
  the user's own bands/workspaces, not public.
  **Make it explicit in-app that the user is responsible for the licence/rights
  to everything they import** (see "Import sources" below).
- **AI features (audio→chords, sheet-photo OCR).** These send user content to
  Anthropic — disclose in a privacy policy; the OCR/transcription output may
  itself derive from copyrighted source (same user-responsibility framing).
- **Fonts/icons already in the app** (Google Fonts OFL, Lucide ISC) — permissive,
  fine; keep the attributions/licenses bundle.

**To-dos this implies:** ship a third-party-licenses screen (Flutter's
`showLicensePage` + Verovio/font notices), add Terms/AUP + privacy policy before
any sharing/AI ships, and prefer a permissively-licensed or clean-room GP parser.

### Import sources & user responsibility (Ultimate Guitar / MusicXML providers)
The user wants easier import "from Ultimate Guitar (guitar) and other providers
(MusicXML)". The legal risk lives **not** in our parser but in *how content is
obtained*. Two very different paths:
- **Safe — user-driven import of content the user already has.** File pick, share
  sheet, **paste text**, or open a file the user exported from MuseScore / Flat /
  Noteflight / Soundslice / Finale / Sibelius / Dorico (all can export MusicXML).
  Here the app is a neutral tool and the user is the actor → fine, *provided* the
  user attests rights.
- **Risky — the app fetches/scrapes a third-party service** (e.g. crawling
  Ultimate Guitar, MuseScore.com). Two problems stack: **(a)** it breaches those
  sites' **Terms of Service** (anti-automation/anti-scraping; UG's ToS governs
  its site/apps/**APIs** and there is **no open third-party API**) → contract /
  possibly CFAA-type exposure, **and (b)** guitar tabs/chords are treated as
  **derivative works** of the underlying composition (NMPA/MPA takedowns; UG only
  shows tabs under its **Harry Fox** licence) → fetching+storing+redistributing
  them is copyright exposure we'd be **inducing**.
  → **Decision: do NOT build a scraper / auto-fetcher for Ultimate Guitar or
  similar.** No bundled credentials, no crawling behind login/paywall. If a
  provider offers an **official, licensed API/partnership**, integrate *that*
  only, on its terms.
- **"Import from URL"** is a grey middle: even just fetching+parsing a page the
  user pastes can implicate that site's ToS. If offered, the *user* supplies the
  link, we show a clear notice that they must have the right to use it and comply
  with the source's terms, and we don't persist the source HTML — but prefer
  paste/file over server-side fetch.

**What the user must confirm in-app (to keep us clean):**
1. **At onboarding:** accept **Terms/AUP + privacy policy** (one-time), stating the
   user is solely responsible for the rights to any content they import, store or
   share, and will respect third-party sites' terms.
2. **At import time:** a short **rights attestation** before the first import (and
   for any URL/paste import): *"I own this content, created it, or have the right
   to use it, and I'm importing it for permitted/personal use."* — a checkbox/
   confirm, remembered per session for file picks, always shown for URL/paste.
3. **For any sharing/sync:** a reminder that distribution beyond their own
   band/workspace may require the rights-holder's permission.
Plus DMCA hygiene once any sharing exists: a designated agent + takedown +
repeat-infringer policy (safe-harbour), and **nominative use only** of provider
names/trademarks (no "powered by Ultimate Guitar" / implied partnership).

---

## 6. Phased Implementation Plan

### Phase 0 — Foundation & Structure  `[x]`
- [x] Create Flutter project (org `app.tvelope`, name `songsetcentral`, all platforms)
- [x] Git init + remote `github.com/tvyzqx/SongSetCentral`
- [x] Write this master plan
- [x] Configure `pubspec.yaml` with full dependency set + assets/fonts
- [x] Scaffold full directory structure (core + features + db) with placeholders
- [x] Core theme + design tokens ("Spotlight" palette, light + dark + stage)
- [x] Core reusable widgets (GlassCard, AppButton, GradientText, EmptyState, GradientBackground)
  — _remaining (AppFab, section cards, shimmer, etc.) added on demand per feature_
- [x] go_router skeleton with shell + bottom nav (Songs / Practice / Collaborate / Profile)
- [x] drift database skeleton + `SyncColumns` mixin + 26 tables across all domains
- [x] l10n setup (de/en) + `l10n.yaml`
- [x] Supabase config + bootstrap (env + prefs) — removed 2026-12-25, see `docs/PROJEKTSTAND.md`
- [x] `main.dart` / `app.dart` wired (riverpod scope, theme, locale, router)
- [x] `flutter analyze` clean (0 issues) + smoke test passing + first commit pushed

### Phase 1 — Song Management  `[x]`
- [x] Song list (search, filter by favorite, sort by title/artist/recent/difficulty)
- [x] Song detail view (per-instrument views: all/guitar/piano/voice/bass/drums)
- [x] Song CRUD + metadata editor (title, artist, composer, lyricist, key, bpm,
  genre, language, duration, difficulty, copyright, ChordPro body)
- [x] ChordPro engine (parser + chord transpose) with unit tests
- [x] Live transpose in detail view (+/- semitones, per-instrument chord hiding)
- [x] Versioning (create snapshot, switch/activate, delete)
- [x] Attachments (pick file + add link, open, delete)
- [x] Tags UI + tag filtering (create tag, assign in editor, filter bar on library)
- [x] Sections structure editor (quick-insert toolbar inserts section labels,
  chord brackets & comments; parser derives sections from them)
- [x] Smart collections + grid view + full-text — grid view ✅, full-text ✅
  (lyrics-aware, markup-stripped, multi-term AND), smart collections ✅
  (All/Recent/Learning/Stage-ready)

### Phase 2 — Smart Song Editor  `[~]`
- [x] ChordPro parser/renderer (canonical format)
- [x] Chord-over-lyrics editor with live preview (quick-insert toolbar +
  segmented edit/preview toggle)
- [x] Transpose/capo engine + Nashville numbers
- [x] Tab editor, basic notation, dynamics/repeats/jumps — structured tab
  editing ✅ (string×column fret-grid builder → aligned ASCII tab in a
  `{sot}/{eot}` block) + dynamics/repeats/jumps markup ✅ (directive-based
  performance markers render as styled badges, round-trip on export, quick-insert
  chips). Tab sections render verbatim in monospace. (Full staff notation is a
  separate engine, out of scope here.)
- [x] Inline comments (song-scoped discussion tab; per-section/line anchoring
  arrives with the collaborative editor)
- [ ] Real-time collaborative editing (needs Supabase sync — Phase 8)

### Phase 3 — Import / Export  `[~]`
- [~] Import: ChordPro ✅ + TXT ✅ (directive metadata extraction) + MusicXML ✅
  (.musicxml/.xml/.mxl → ChordPro) + MIDI ✅ (metadata); AI photo/PDF ✅;
  Guitar Pro still pending. **NB:** these are *flattening* importers; the
  lossless note-level pipeline (MusicXML/GP ↔ `SongScore`) is designed in §5A
  and supersedes them for the notation view. **Wired ✅** — the library "Import
  MusicXML / Guitar Pro" action now parses to a `SongScore` first (notes kept,
  stored as `scoreDoc` + a derived ChordPro body), falling back to flattening.
- [~] AI import (audio/photo → chords/lyrics/structure/key/bpm) — server-proxied
  AiClient foundation + photo/PDF → ChordPro (OCR) shipped; audio pending
- [~] Export: ChordPro ✅ (.cho share) + PDF ✅ (single-column + balanced
  two-column "2-up" with safe single-column fallback, offline built-in fonts) +
  MIDI ✅ (chord-block SMF, `core/music/midi_export.dart`) + setlist run sheets
  ✅; offline packages still pending

### Phase 4 — Performance / Stage Mode  `[~]`
- [x] Stage view (large type, high contrast, OLED dark, configurable)
- [x] Auto-scroll (manual px/sec / timed whole-sheet / BPM tempo-locked)
- [x] Bluetooth foot pedal support — handled via HID key events (covers the
  common AirTurn/PageFlip/Coda pedals that present as keyboards, + external
  keyboards); custom-GATT-only pedals would need a device-specific profile
- [~] Performance helpers (announcements, changeover notes, capo/instrument
  reminders) — pre-song reminder overlay done (sounding key incl. transpose,
  capo suggestion, tempo; dismiss to start). Changeover notes need a new
  song/setlist field (schema change) — still pending.
- [ ] "Follow the Leader" real-time page sync
- [x] Setlist playback navigation — Stage-Mode setlist runner
  (`features/setlists/setlist_runner_screen.dart`, route
  `/collaborate/setlists/:id/run`) chains the running order through Stage Mode;
  pure `SetlistRunner` (`data/setlist_runner.dart`) drives prev/next + position,
  StageScreen gained setlist hooks. Launched from a play action in the builder.

### Phase 5 — Practice Studio  `[~]`
- [x] Practice session runner + timer (start/pause/resume, save/discard with
  optional note → `practice_sessions`; history list + this-week & streak stats)
- [~] Loop mode (A/B), smart loop (hard-spot detection) — A/B loop player
  done (`loop_logic.dart` + `LoopRepository` on `loop_markers`,
  `loop_player_screen.dart`: waveform, A/B markers, hands-free looping,
  slow-down, saved loops). Auto hard-spot detection still pending (needs audio
  analysis).
- [x] Speed trainer (gradual tempo ramp) — pure `speed_ramp.dart` ramp maths +
  a screen that drives the metronome engine and steps the tempo every N bars
  (start/target/increment/bars configurable, ramps up or down)
- [~] Audio engine: time-stretch slow-down, count-in, EQ — count-in done
  (pure `core/audio/metronome_schedule.dart` + `MetronomeEngine.start(countInBeats:)`,
  off/1/2-bar selector + countdown in the metronome); a rate-based slow-down
  ships in the A/B loop player. True (pitch-preserving) time-stretch and EQ
  still pending.
- [x] Built-in Metronome (SoLoud low-latency clicks, tap-tempo, beats/bar)
- [x] Built-in Tuner (chromatic; YIN mic pitch detection + ±cents needle,
  pure pitch math in core/music/pitch.dart). Instrument presets ✅
  (guitar/drop-D/bass/ukulele/violin string-snapping in
  core/music/instrument_tuning.dart, chip selector in the tuner).
- [~] Live feedback (pitch/intonation/rhythm via mic) — intonation trainer
  shipped (target note + live cents-to-target feedback + rolling hold score);
  rhythm/onset feedback still pending
- [ ] Stem separation ("mute/solo my part") via AI
- [x] Progress analysis (charts, success/error rate, mastery) — pure
  `progress_analysis.dart` (zero-filled daily/weekly buckets, success-rate
  average, per-song totals) surfaced by `progress_screen.dart` (fl_chart bar
  charts + stat tiles + "most practised" breakdown)
- [~] Gamification (streaks, XP, badges, goals) — XP/level + day-streak engine
  done (`gamification_logic.dart` + `GamificationRepository`); badges
  (`achievements.dart`, 11-badge catalog, monotonic so computed live) + weekly
  practice goal (prefs-backed target + progress) shown on a new Achievements
  screen. Only optional leaderboards remain (need Phase-6 workspaces).
- [ ] AI practice plan generator

### Phase 6 — Workspaces, Roles & Collaboration  `[ ]`
- [ ] Workspace CRUD (band/choir/ensemble/school/project)
- [ ] Membership + roles & permissions enforcement
- [ ] Invite via QR / link / email
- [~] Choir voices (SATB+): per-voice notes/audio/exercises + mixes
  (own only / own loud / all / piano accompaniment) — local part shipped with
  **divisi**: sections (Bass) with equal divisi parts (Bass 1/Bass 2, range not
  rank; arbitrary count for orchestral 1st/2nd/3rd) via a new
  `song_voices.parentId` (schemaVersion 2, incremental `addColumn` migration).
  Voices CRUD (presets + custom, split-in-2 / add-part, rename, reorder
  sections, cascade delete) + per-voice **file** scoping via
  `song_attachments.voiceId`: assign menu (sections + indented parts) and a
  files list grouped by section → shared files then each part's files. Per-voice
  *notes/exercises* (need a notes column → migration) and *mixes* (need
  multi-user/audio) still pending.
- [ ] Group chat, event chat, song discussions
- [~] Notifications (push + in-app) — local notifications done
  (`NotificationService`: scheduled event reminders, permission-aware); remote
  push (FCM/OneSignal) still needs a backend project

### Phase 7 — Events & Rehearsals  `[~]`
- [x] Event management (date/time/location/logistics/contacts) — event detail
  screen (header, logistics, linked setlists) + full edit form (title, type,
  start/end pickers, all logistics fields); reminder reschedules on save.
- [x] RSVP (yes/maybe/no) — local-user RSVP segmented control on the event
  detail (multi-user tallies arrive with workspaces in Phase 6).
- [x] Setlist builder + Smart Setlist (key/energy/duration analysis) — the
  Smart-Setlist analysis *engine* (pure `core/music/setlist_analysis.dart`:
  circle-of-fifths key flow, awkward-jump flags, tempo curve, total duration with
  changeover buffers) is now surfaced by the builder UI (`features/setlists/`):
  list + create/rename/delete, multi-select song picker, drag-reorder running
  order, live analysis card (runtime, tempo-curve bar chart, awkward-jump flags).
- [x] Event documents (run sheets, stage plans, PDFs) — setlist run-sheet PDF
  export (`features/setlists/data/setlist_export.dart`) **and** per-event
  document attachments (run sheet / stage plan / document file picks + links) on
  the existing `event_documents` table; Documents card on the event detail.
- [x] Rehearsal planning (agenda, song selection, goals)
- [~] Rehearsal follow-up (insights, tasks, open points) — follow-up note field
  + checkable to-dos shipped; richer post-rehearsal insights still open
- [~] Task management (assignable to-dos) — rehearsal-scoped to-dos done
  (`workspace_tasks`); assignee picker arrives with Phase-6 workspaces
- [x] Availability polls
- [~] Calendar integration (ICS / system / Google) — ICS (RFC 5545) export
  shipped: per-event "Add to calendar" + "Export calendar (.ics)" for the whole
  list, shared via the system sheet (imports into any calendar app). Live
  Google two-way sync / ICS subscribe URL still pending.

### Phase 8 — Sync, Offline & Settings  `[ ]`
- [x] Sync with the group's own server, conflict resolution per field (no realtime)
- [x] WebDAV single-user sync (Nextcloud/ownCloud/Synology/NAS) — user-supplied
  endpoint (infra-free): push/pull the whole-DB backup JSON. Pure
  `core/sync/webdav_config.dart` (URL/dir/path normalization) + `WebDavSyncService`
  over `webdav_client` and the existing `DatabaseBackup`; config in prefs,
  password in `flutter_secure_storage`. Settings card (Save/Test/Upload/Download,
  download confirms before the destructive restore). (Realtime/merge conflict
  resolution is the separate Supabase line.)
- [~] Offline package management + attachment caching — attachment caching ✅
  (download a remote attachment to a local cache dir → its `localPath`, so it's
  offline-ready; per-attachment download/evict in the song attachments tab +
  an Offline-cache card in settings showing size & clear-all). **Bundle prefetch ✅**
  (whole-setlist offline download: pure `core/cache/bundle_prefetch.dart` +
  `AttachmentCacheService.prefetch` with a progress dialog in the setlist
  builder). No schema change (reuses `song_attachments.localPath`/`remoteUrl`).
  Event-bundle prefetch could follow the same pattern.
- [ ] Sync status UI
- [~] Settings (theme, locale, sync backend, account, security/biometric lock)
  — theme/locale/accessibility/AI/backup settings shipped; **security/biometric
  app lock ✅** (pure `core/security/app_lock_settings.dart` + lifecycle gate,
  `local_auth` biometric/device-credential prompt); sync-backend/account still
  pending (need Phase-8 sync infra)
- [x] Backup / restore — library backup ✅ (export all songs to a JSON file +
  additive restore; `features/songs/data/library_backup.dart`) **and** full-DB
  backup ✅ (every table dumped/reloaded generically via raw SQL over
  `allTables`; `db/db_backup.dart` + pure `core/backup/db_backup_codec.dart`,
  destructive restore with schema-version guard + confirm).
- [ ] Home-screen widgets
- [x] Onboarding + profile setup — first-run welcome flow (intro slides + name
  step) gated in `app.dart` via a prefs-backed `profileSettingsProvider`; the
  display name shows on a new profile header card and is editable. Pure
  `core/profile/profile_settings.dart`. A "Replay intro" entry in settings
  re-runs the flow via `resetOnboarding()`.

### Phase 9 — AI Suite (Claude)  `[~]`
- [~] Server proxy for Anthropic API (key never on device) — on-device
  AiClient + Anthropic pass-through client done; the proxy server itself is
  external/not yet deployed (feature disabled until configured)
- [ ] Audio → chords/structure/key/bpm
- [x] Photo/PDF → ChordPro (OCR) — via the proxied AiClient
- [x] Transpose / simplify chords / capo suggestions (simplify: `Chord.simplified` + song-detail chip)
  (Setlist analysis already done, see below)
- [ ] Leadsheet & 2nd-voice/harmony generation
- [ ] Setlist analysis + duration calc
- [ ] "Explain this progression" / coaching hints

### Phase 10 — Polish, QA & Release  `[ ]`
- [~] Accessibility pass (dyslexia font, large text, contrast, screen reader)
  — readable font (Lexend), app-wide text scale, high-contrast theme and
  reduce-motion all shipped (persisted, applied app-wide); screen-reader pass:
  tooltip/semantics labels on every icon-only button, composite labels on song
  list/grid cards, spoken summaries on the (canvas-only) progress charts and
  value formatters on sliders (`core/accessibility/semantic_labels.dart`).
  Composite `joinSemantics` labels now also cover the events / setlists /
  rehearsals / polls list tiles. Remaining: dyslexia-font + contrast already
  shipped; this line is effectively complete bar future per-screen sweeps.
- [x] Empty/loading/error states everywhere — shared `LoadingState` (with a
  screen-reader label) + `ErrorState` (friendly, never leaks exception text)
  now back every `AsyncValue.when`; list empty states already via `EmptyState`
- [x] Animations & transitions polish — reduce-motion-aware entrance helper
  (`core/widgets/motion.dart`: `motionEnabled` + `.entrance`/`.popIn`, no-ops
  when `MediaQuery.disableAnimations`) applied to EmptyState, the practice
  studio cards (staggered), the setlist analysis card and the library FAB; plus
  consistent reduce-motion-aware page transitions on every pushed route
  (`core/routing/app_transitions.dart`).
- [~] Tests (unit: parsers/engines; widget: key screens) — extensive unit tests
  for parsers/engines/pure logic throughout; **widget tests for key screens** now
  added (songs library + setlists list) via a reusable in-memory-drift + mock-prefs
  + reduce-motion harness (`test/songs_screen_test.dart`, `setlists_screen_test.dart`).
  More screens (metronome, profile, setlist builder) can reuse the harness.
- [x] App icons + splash — brand-mark PNGs generated from the SVG via
  `tool/generate_icons.dart` (no external graphics tool needed), then
  `flutter_launcher_icons` (Android legacy + adaptive, iOS) and
  `flutter_native_splash` (dark splash + centred logo) run across platforms.
- [ ] Store assets (descriptions, screenshots) — Apple + Android
- [~] CI (codemagic) + signing — `codemagic.yaml` with a `quality` workflow
  (pub get → gen-l10n + build_runner → analyze → test on every push/PR) and a
  `release` workflow (unsigned APK out of the box, with commented android/iOS
  signing + Play/App-Store publishing blocks ready to enable once creds are added
  in the Codemagic UI). Actual signing keys/certs still to be provisioned.
- [ ] Performance profiling

---

## 7. Cross-Session Working Agreement

- Always read this file first; update checkboxes + "Current Status" last.
- One feature folder at a time; keep `flutter analyze` clean before committing.
- Run `dart run build_runner build` after touching drift tables.
- Commit per logical unit; push to `main`.
- Never hardcode strings (use l10n) or colors/spacing (use tokens) in shipped UI.

---

## 8. Current Status

**Last updated:** 2026-06-10

**Practice follow-ups: guitar tab-fretting, piano MIDI-in, grand staff ✅ (2026-06-10, session 21 cont.)**
- **Guitar tab fretting**: pure `assignFret(midi, tuning)` (highest string / lowest
  practical fret) wired through `ExerciseVoicing.stringTuning` → generated guitar
  exercises now carry `fretted` + per-note `FretPosition`, so they render as real
  **tab** (exercise preview is lens-aware: tab for guitar, staff otherwise).
- **Piano grand staff**: `ExerciseVoicing.staffCount`/`secondVoiceShift` → piano
  exercises generate a 2nd (left-hand) voice an octave below; `songScoreToMusicXml`
  now emits `<staves>`, a clef per staff (treble+bass) and per-note `<staff>`.
  **Verified**: the multi-staff feed engraves in the bundled Verovio WASM (headless
  render → 2 staff systems, 18 notes, no log errors).
- **Piano MIDI-in range capture**: `RangeCapture.midiIn` opens a MIDI sheet
  (`flutter_midi_command`: connect devices → parse note-on → capture lowest/highest),
  with a graceful "connect a MIDI instrument" empty state. Mic capture (voice/flute/
  guitar) and MIDI capture (piano) dispatch from the same range card.
- +6 tests (fret assignment, fretted/tab part, grand-staff MusicXML). `flutter
  analyze` clean, **520 tests**, macOS build green.

**Flute/Guitar/Piano profiles + profile picker + loop range ✅ (2026-06-09, session 21 cont.)**
- Proved the practice abstraction by adding three instrument profiles as pure
  additions (no new UI/playback): `fluteProfile` (micPitch, staff, GM 73),
  `guitarProfile` (micPitch, tab default lens, GM 24; per-note tab fretting is a
  follow-up — exercises render as standard notation for now), `pianoProfile`
  (manual range, staff, GM 0; MIDI-in capture is a follow-up). They share a
  generic, syllable-free `_instrumentExercises` set; voice keeps its syllable
  exercises.
- `ExerciseTrainerScreen` gained an **in-AppBar profile switcher** over
  `kPracticeProfiles`; range-capture wording adapts (sing vs play) and only shows
  for micPitch profiles. Practice-tab entry relabelled "Exercises/Übungen".
- **Loop measure-range UI**: notation_view's Loop reveals a compact from–to bar
  (1-based) that feeds `buildPlaybackSchedule(region:)`, so you can drill a single
  passage. l10n DE/EN.
- `flutter analyze` clean, **516 tests**, macOS build green.

**Instrument-agnostic practice core + PracticeProfile ✅ (2026-06-09, session 21)**
- Factored the shared practice structure so any instrument layers on one engine
  (the vocal feature is now its first profile, not a one-off):
  - `features/practice/core/`: `PitchRange` (was VocalRange), `PracticeExercise`
    + `ExerciseVoicing` + `generateExercise` (was the Vocal* trio) — the pattern
    generator is instrument-agnostic; the voicing (clef/program/kind/lyrics) is
    the only per-instrument input. `PracticeRegion` (the loop primitive).
  - `PracticeProfile` (id, defaultLens, `rangeCapture` {manual/micPitch/midiIn/
    none}, voicing, exercises) + `voiceProfile`/`kPracticeProfiles`/`profileById`.
    Guitar/flute/piano = add a profile (+ MIDI-in/tab specifics), no new UI.
  - `practice_range_provider` keyed by profile id. `ExerciseTrainerScreen(profile)`
    replaced `VocalWarmupScreen` (range-capture button only for micPitch). Route
    `/practice/vocal` → voiceProfile.
- **Region/loop playback**: `buildPlaybackSchedule` gained a `region`
  (from/to measure, re-zeroed) and `SongPlayer.play(loop:)` loops the source;
  notation_view Score tab got a Loop toggle. The "set a loop to drill a passage"
  mechanic is now instrument-agnostic.
- `flutter analyze` clean, **515 tests**, macOS build green. Next instruments are
  pure additions (profile + exercises + capture mode).

**Vocal warm-ups (range-oriented singing exercises) ✅ (2026-06-08, session 20 cont.)**
- New Practice tool built directly on the session-20 engine (generates exercises
  as `SongScore`s → Verovio render + per-part synth playback). Pure
  `features/practice/vocal/`: `VocalRange` model, an exercise catalog (scales,
  arpeggio, agility, sustain, octave leaps + **range-builders**), and
  `generateVocalExercise()` — tiles the pattern chromatically across the singer's
  range (up then down); normal exercises stay inside the range, range-builders
  push past the top/bottom by a stretch margin. **+13 tests.**
- `VocalRange` persisted (shared_preferences). `VocalWarmupScreen`: range steppers
  + **"sing your range"** (mic + `pitch_detector_dart` captures lowest/highest),
  exercise list (Normal vs Extend-your-range), live Verovio preview, Play/Stop +
  tempo via the synth, optional **save as song**. Route `/practice/vocal` +
  Practice-tab entry. l10n DE/EN. `flutter analyze` clean, **511 tests**, macOS
  build green.

**Verovio id-passthrough PROVEN + per-part playback ✅ (2026-06-08, session 20)**
- **De-risked the §5A "main engineering risk" deterministically.** Rendered the
  exact app feed (`songScoreToMusicXml`, incl. a chord + rest) through the bundled
  Verovio WASM (headless) and confirmed every SVG `.note`/`.rest` id matches
  `scoreElementId` (chord members keep the `_n` suffix `parseScoreElementId`
  tolerates). So Verovio passes the MusicXML `<note id>` straight into the SVG —
  tap-selection AND the editor's `ScoreAddress` contract hold on a real engine.
  The full *interactive* on-device walkthrough (file-dialog import, in-webview note
  tapping, lens/preset/editor, screenshots) remains the user's `/run`/`/verify`
  step — not automatable here (macOS Accessibility is permission-gated; the live
  WKWebView can't be driven headlessly).
- **Per-part playback ("hear/solo my part")** — the headline feature:
  - Pure `core/audio/playback_schedule.dart` (`buildPlaybackSchedule`): visible
    parts → absolute-time `ScheduledNote`s honouring the tempo map, a practice
    `tempoFactor` (0.5–1.5×), per-part transpose, GM channel + percussion→ch9
    (mirrors `song_score_midi.dart`). Pure/engine-agnostic; **12 tests**.
  - Engine-agnostic `SongPlayer` (`song_player.dart`) + `SoundfontSongPlayer`:
    renders the schedule offline in a `compute` isolate via **dart_melty_soundfont**
    (pure-Dart SF2 synth), wraps PCM in a WAV (pure `wav.dart`, **+2 tests**), plays
    through **flutter_soloud**. Degrades to `PlaybackStatus.unavailable` (clear
    message) when no SoundFont is bundled. Synth output **verified audible** against
    a real GM SoundFont (peak/non-silence asserted).
  - **Score tab Play/Stop + tempo selector** wired to the live SongView visibility,
    so soloing a voice both shows and sounds only that line. Tempo from
    `global.tempoMap`, else `song.bpm`. l10n DE/EN.
  - GM `.sf2` is a documented **drop-in** (`assets/soundfonts/` + README; pubspec
    dir asset; conditional licence registration via `showLicensePage`). The binary
    itself isn't committed (a licence + app-size choice) — README has the steps.
- `flutter analyze` clean, **498 tests** (+14), macOS build green. Remaining:
  interactive device walkthrough + screenshots; bundle/choose the SoundFont;
  dynamics-aware velocity; SATB/tab editor input; profile-aware PDF.

**MusicXML exporter + persisted presets + Stage-1 editor ✅ (2026-06-08, session 19 cont.)**
- Worked the remaining §5A open points after the render surface:
- **MusicXML exporter** `core/music/song_score_export_musicxml.dart` (interchange,
  distinct from the render feed): identification/encoding, MIDI instruments,
  `<transpose>`, `<harmony>`, directions/tempo, per-note articulations/techniques/
  dynamics, tab `<technical>` string/fret, repeat barlines, `nativeExt['musicxml']`
  replay; importer round-trip. UI "Export MusicXML" in the song overflow menu.
- **Persisted view presets + isolation**: pure `features/songs/data/song_view.dart`
  (`SongView`/`SongViewPreset`/`NotationLens`, `effectiveVisible`, JSON) +
  `song_view_provider.dart` (`AsyncNotifierProvider.family` over shared_preferences).
  Score tab drives visibility/lens from it + a preset bar (All/save/apply/delete).
  **Stage mode performs only the visible parts** when a `SongScore` + hiding
  selection exist (tenor performs his line).
- **Stage-1 notation editor**: pure `core/music/song_score_edit.dart` (immutable
  edit ops + `pitchFromMidi`, addressed by `ScoreAddress`) + `notation_editor_
  screen.dart` (palette: select-by-tap, duration/pitch/octave/rest/delete, add
  notes/rests/measures, Verovio re-render, Save). Route `/songs/:id/notation-edit`,
  entered from the Score tab. Added `copyWith` to `MusicEvent`/`Voice`/`Measure`/
  `NoteDuration`.
- `flutter analyze` clean, **484 tests** (+28: 7 exporter, 7 SongView, 14 edit).
  Remaining/env-bound: device render/tap-select + screenshots; per-part playback;
  SATB/tab/chord-symbol editor input; profile-aware PDF.

**Verovio render surface + view-profile lenses + licences ✅ (2026-06-08, session 19)**
- **Guitar Pro export dropped** (user: legally too sensitive to *write* Arobas'
  proprietary container). GP **import** for interop stays; the deferred exporter
  work is now **MusicXML-only**. Plan §5A Goal / round-trip / phasing / legal notes
  updated accordingly. *(No export code existed yet — this was a goal/plan change.)*
- **On-screen Verovio notation view** (the §5A "main engineering risk", now wired):
  `core/notation/verovio_view.dart` (conditional-export barrel) + `verovio_view_io.dart`
  (native: `flutter_inappwebview` hosting the WASM toolkit, served over an
  `InAppLocalhostServer` loopback origin so WASM can instantiate) + `verovio_view_web.dart`
  (direct `dart:js_interop`, no webview) + `assets/verovio/index.html` driver page.
  Feed = `songScoreToMusicXml`; **not** re-serialized. Tap on a note → SVG element id
  → JS↔Dart bridge → `parseScoreElementId` → `ScoreAddress.resolve` → live event.
- **Score tab** in song detail (`features/songs/widgets/notation_view.dart`): a
  switchable **lens** (Staff = Verovio · Tab = `songScorePartToTab` · Chords =
  `songScoreToChordPro`) + **per-part visibility chips** ("one song, many lenses";
  tenor can isolate his line). New providers `songScoreProvider`/`songPartsProvider`.
  A selection banner shows the tapped note's pitch names (visible hit-testing proof).
- **Verovio bundled** (`assets/verovio/verovio-toolkit-wasm.js`, LGPLv3, unmodified,
  runtime-loaded) + COPYING/LGPL/NOTICE. **Third-party-licences screen**: licences
  registered with `LicenseRegistry` at startup (`core/licenses/third_party_licenses.dart`)
  + a "Open-source licences" entry (`showLicensePage`) in Settings.
- macOS entitlements: added `network.client` (+ `network.server` on Release) for the
  loopback webview. `flutter_inappwebview` + `web` added to pubspec; l10n DE/EN.
- `flutter analyze` clean, **456 tests** (+1 NotationView empty-state widget test;
  the WASM render itself is device-only). **Remaining/env-bound:** real-device render
  of `.musicxml`/`.gp` + tap-select + part-toggle + per-voice MIDI playback +
  screenshots (user `/run`/`/verify`); the Stage-1 notation editor; saved
  view-presets + part isolation in practice/Stage; MusicXML exporter.

**Wire SongScore import into the library UI ✅ (2026-06-08, session 18)**
- Connects the whole pipeline end-to-end: pick a file → parse to `SongScore` →
  store `scoreDoc` + parts mirror + a derived ChordPro body → song opens and
  renders in the existing UI.
- Pure dispatcher `features/songs/data/score_import.dart`: `parseMusicScoreFile`
  (routes by extension then content-sniffs — MusicXML vs Guitar Pro `.gp`),
  `isUnsupportedGuitarPro` (precise message for legacy `.gp3/4/5`/`.gpx`),
  `kScoreImportExtensions`. `SongRepository.importSongScore` (creates the song
  with the projected ChordPro body + composer, then `saveSongScore`).
- `songs_screen.dart` "Import MusicXML / Guitar Pro" now: SongScore path first →
  fallback to MusicXML flatten → precise error (incl. deferred-GP hint). Picker
  accepts `.musicxml/.xml/.mxl/.gp/.gpx/.gp5/.gp4/.gp3`. l10n DE/EN.
- +7 tests (dispatch + in-memory import round-trip). `flutter analyze` clean,
  **455 tests**. The note-level views (Verovio render surface, editor) remain the
  env-bound UI work.

**Verovio prototype: MusicXML render feed + SVG-id hit-testing ✅ (2026-06-08, session 18)**
- De-risks the two things §5A said the Verovio prototype must prove, in pure,
  unit-testable code (the WASM render itself is env-bound — browser/device — and
  remains, like the other deferred device-only work).
- `core/music/song_score_musicxml.dart`: `songScoreToMusicXml(score,
  {visibleParts})` emits a `score-partwise` render feed (work meta, attributes:
  divisions/key/time/clef/transpose, notes/rests/chords, voices with `<backup>`,
  durations type/dots/tuplet, ties, lyrics) — **not** the lossless export (that's
  still deferred), just what Verovio needs to engrave. Each note gets a stable
  `xml:id` via `scoreElementId(partIdx,measure,voice,event)`.
- Hit-testing contract: `parseScoreElementId` decodes a clicked SVG element id
  (tolerating the chord-member `_n` suffix and Verovio's prefix wrapping) back to
  a `ScoreAddress`, and `ScoreAddress.resolve(score)` returns the live
  `MusicEvent` (null if edited away) — the model-edit→re-render→click loop's
  backbone.
- +12 tests incl. a MusicXML→importer round-trip proving notes survive the feed.
  `flutter analyze` clean, **448 tests**. Remaining §5A: wire the Verovio WASM
  toolkit + render surface on web/native (env-bound), then the structured editor.

**`SongScore` MIDI projection + storage/migration ✅ (2026-06-08, session 18)**
- **MIDI** `core/music/song_score_midi.dart` — `songScoreToMidi`: a format-1 SMF
  with a conductor track (tempo + time sig) and one track per visible part, real
  pitches with `quarterLength` durations, per-part transpose applied to the
  sounding pitch, percussion parts routed to channel 9, `visibleParts` filter
  (basis for "hear/solo/mute my part"). Verified by parsing back through the
  existing `MidiFileInfo` reader. +6 tests.
- **Storage** (schema **v3**): `scoreDoc` + `scoreFormatVersion` columns on
  `songs` *and* `song_versions`, plus a new denormalized **`song_parts`** mirror
  table (id/songId/versionId/parentId/name/kind/clef/transpose/tuning/capo/
  midiProgram/defaultVisible/color/position + SyncColumns). Incremental migration
  (sequential `addColumn` steps + `createTable`, tester data survives;
  build_runner ran). `SongRepository.saveSongScore` (encode doc + rebuild the
  mirror in a txn), `loadSongScore`, `watchSongParts`; pure
  `features/songs/data/song_score_parts.dart` mapper (clef string / tuning CSV /
  ordering). +12 tests (pure mapper + in-memory drift round-trip). `song_voices`
  still coexists for the live choir feature.
- `flutter analyze` clean, **442 tests** (+14). Next §5A: the Verovio (WASM)
  notation render prototype.

**Derived projections: `SongScore` → ChordPro + tab ✅ (2026-06-08, session 18)**
- Skipped exporters per user; built the §5A "derived projections" item instead so
  an imported score is immediately renderable through the existing ChordPro UI.
  Pure `core/music/song_score_projection.dart` (no Flutter/drift):
  - `songScoreToChordPro(score, {visibleParts, includeTab})` — header directives
    (title/composer/lyricist + key from fifths + tempo), chords placed over lyric
    syllables **by beat** (using the new `NoteDuration.quarterLength`), global
    sections become `{comment:}`-labelled blocks, and an **instrumental/solo
    section of a fretted part renders as a real `{start_of_tab}` block** (the §5A
    "inline tab for solos" goal) via `tab.dart`. `visibleParts` honours the
    one-song-many-lenses visibility model.
  - `songScorePartToTab(score, partId)` — a fretted part → labelled tab block
    (basis of the dedicated tab/Guitar view).
- Added `NoteDuration.quarterLength` to the model (base/dots/tuplet → quarters).
- +12 tests (quarterLength, header, chord-over-lyric beat alignment, section
  slicing, solo→tab, visibility filter, part-tab). `flutter analyze` clean,
  **428 tests**. Next §5A: storage (`scoreDoc` on arrangements + `song_parts`
  + migration), then Verovio.

**MusicXML + Guitar-Pro → `SongScore` importers ✅ (2026-06-08, session 18)**
- Second §5A phasing item (importers, partial). Both are pure (`xml`/`archive`
  only) and feed the canonical model — no flattening.
- **MusicXML** `core/music/musicxml_score.dart` (`MusicXmlScoreImport.fromBytes`
  handles `.mxl` zip + plain XML, `.parse` for text): keeps pitches, rhythms
  (type/dots/tuplets), ties, **multiple voices**, **chord-merge** (`<chord/>`),
  lyrics (verse + syllabic), articulations, clefs, transpose, and a de-duplicated
  global key/time/tempo timeline + `<harmony>` chord symbols with beat offsets.
  Coexists with the old ChordPro-flattening `musicxml.dart`. +13 tests.
- **Guitar Pro** `core/music/guitarpro.dart`: parses the modern **`.gp` (GP7/8)**
  container = zip → `Content/score.gpif` (XML). Reads tracks (name/short/midi),
  **tuning** (reversed to string-1-highest) + capo, the master time/key/tempo, and
  bars→voices→beats→notes — each note keeps its **fret position AND a pitch derived
  from tuning+fret** (renders as staff *and* tab), rhythms (NoteValue/dots/tuplet)
  and ties; multi-note beats → chords; empty beats → rests. `detectFormat` also
  recognises legacy `.gp3/4/5` (binary) and GP6 `.gpx` (BCFZ) but those are
  **deferred** (need sample files). +12 tests.
- `flutter analyze` clean, **420 tests** (+25). Next §5A item: exporters
  (`SongScore →` MusicXML / Guitar Pro) with `nativeExt` replay.

**`SongScore` model + JSON codec ✅ (2026-06-07, session 17)**
- First §5A phasing item built: pure `core/music/song_score.dart` (no Flutter/drift
  deps). `SongScore` (work + global timeline + parts + per-element `nativeExt`
  passthrough) down to measures/voices/events; a `MusicEvent` carries **both**
  `pitches` (MusicXML) **and** `fretting`+`techniques` (Guitar Pro), so one part
  renders as staff/tab/both. Full hand-written `toJson`/`fromJson` (omits
  nulls/defaults → compact, round-trip-stable; tolerant of stringly-typed input)
  + a versioned String envelope (`encodeSongScore`/`decodeSongScore`). Choir
  voices/divisi modelled via `Part.kind=voice` + `parentId`.
- `song_score_test.dart` (+14, total **395**): rich-score round-trip (object +
  string envelope), compact-encoding/defaults, tolerant parsing, helpers
  (`partById`, `topLevelParts`, `isDivisi`/`isFretted`, `Pitch.midiNote`, copyWith).
  `flutter analyze` clean.
- Next §5A item: importers → `SongScore` (extend MusicXML to stop flattening; add
  Guitar Pro).

**Canonical `SongScore` model — design approved (2026-06-07, session 17)**
- Decided to evolve the canonical format from ChordPro-only to **`SongScore`**, a
  note-level **superset of MusicXML + Guitar Pro** so a song can be shown as
  chords *and* real notation, instruments/voices can be toggled, and we can
  round-trip export to both formats without musical data loss (per-element
  `nativeExt` passthrough for byte-faithful same-format export). Full design,
  storage impact, migration and implementation phasing written up in **§5A**.
- Renderer decision for the notation view: **Verovio (WASM)** — main engineering
  risk, prototype before freezing the schema.
- **In-app notation editor required** (not just import), delivered **staged**:
  Stage-1 structured/palette entry (MVP) → Stage-2 WYSIWYG (later), both on the
  same `SongScore` model. Verovio is renderer-only, so editing = edit model →
  re-render + SVG-id hit-testing for click selection (the prototype must prove this
  loop). Editor must cover melody, SATB+divisi, tab and chord symbols.
- **Flexibility principle:** one song, many lenses — view (notation/tab/chords) is
  chosen *per part, per user, at runtime* and rendered lazily; band/choir/solo are
  saved visibility+view presets, not separate songs.
- **View profiles** (UI): **Chords** (ChordPro **with inline tab passages** so a
  guitar solo shows as real tab at the right spot), **Guitar-Pro style** (standard
  notation over tab), **Classical staff** (singers/classical). One instrument part
  carries both `pitches`+`fretting`, so the same part renders as staff/tab/both.
- **Part isolation** must flow into **practice *and* Stage/performance** (a tenor
  hides other parts to rehearse & perform only his line, with per-part playback);
  PDF export is part/profile-aware.
- **Open risks logged** (§5A): real-time collab on a `scoreDoc` blob (start
  last-write-wins), notation paging/auto-scroll in Stage Mode, Verovio LGPL
  linking, a11y of the notation view.
- **Legal/licensing check** (§5A, not legal advice): direction is viable, no
  blocker. Verovio = LGPLv3 (use unmodified, runtime-loaded WASM, ship licenses);
  MusicXML/ChordPro open; Guitar Pro is proprietary but interop-reverse-engineering
  is generally allowed — **don't lift GPL code (TuxGuitar)**, use the trademark
  only nominatively. Biggest real exposure = **user-imported copyrighted content**
  → needs Terms/AUP + privacy policy (esp. before sharing/AI), plus a third-party
  licenses screen.
- **Import sources decision** (§5A): **no scraper/auto-fetch for Ultimate Guitar or
  similar** (breaches their ToS + tabs are licensed derivative works). Import stays
  **user-driven** (file/paste/share, or the user's own MusicXML export from
  MuseScore/Flat/Noteflight/Finale/Sibelius/Dorico); official licensed APIs only if
  offered. **User must confirm responsibility for rights:** Terms/AUP at onboarding
  + a rights attestation at import time (always for URL/paste).
- **Plan only this session** — no code; existing flattening importers (§Phase 3)
  remain until the lossless pipeline is built.

**Batch: 5 unblocked features ✅ (2026-06-07, session 16)**
- **Event documents (Phase 7) ✅** — `EventsRepository` watch/add/delete over the
  existing `event_documents` table + `eventDocumentsProvider`; a Documents card on
  the event detail (run sheet / stage plan / document file picks + links, open,
  delete). No schema change.
- **Offline bundle prefetch (Phase 8) ✅** — pure `core/cache/bundle_prefetch.dart`
  (`prefetchTargets` + `BundlePrefetchResult`, +6 tests); `SongRepository.
  attachmentsForSongs`; `AttachmentCacheService.prefetch` (reports done/total). A
  "download for offline" action in the setlist builder with a live progress dialog.
- **CI (Phase 10) ✅** — `codemagic.yaml`: `quality` (analyze + test on push/PR) and
  `release` (unsigned APK now; signing/publishing blocks commented, ready to enable).
- **Widget tests for key screens (Phase 10) ✅** — reusable harness (in-memory drift +
  mock prefs + reduce-motion + app l10n). `songs_screen_test.dart` (empty / lists /
  search) and `setlists_screen_test.dart` (empty / lists), +5 tests. A `settle()`
  helper flushes drift's stream-cancel cleanup timer.
- **WebDAV single-user sync (Phase 8) ✅** — pure `core/sync/webdav_config.dart`
  (URL/dir/path normalization, +11 tests); `WebDavSyncService` over `webdav_client`
  + the existing `DatabaseBackup` (test/push/pull); config in prefs, password in
  `flutter_secure_storage`; settings card (Save/Test/Upload/Download, destructive
  download confirmed). Infra-free (user supplies their own endpoint).
- `flutter analyze` clean, **381 tests**. Still deferred (env-bound, not code-bound):
  Home-screen widgets (need native per-platform widget layouts + device verify) and
  Guitar-Pro import (large GP3-5/GPX binary parser, needs sample files to verify).

**Choir-voices management — local part ✅ (2026-06-07, session 16)**
- Phase 6 first local slice on the existing `song_voices` table +
  `song_attachments.voiceId` — **no schema change**. Pure
  `features/songs/data/song_voices.dart` (no Flutter/drift deps): `VoicePreset`
  (SATB+ in conventional score order: soprano/mezzo/alto/tenor/baritone/bass,
  stable `key`), `normalizeVoiceName` (trim/collapse/cap 40, null when blank),
  `nextVoicePosition`, `reorderIds` (ReorderableListView index convention) and a
  generic `groupAttachmentsByVoice` → ordered `VoiceBucket`s (one per voice,
  kept even when empty, + a trailing unassigned bucket that also catches
  orphans whose voice was deleted). +15 tests.
- `SongRepository`: `watchVoices`/`addVoice`/`renameVoice`/`setVoicePositions`/
  `deleteVoice` (soft-delete **and** un-assigns its files in one txn) +
  `setAttachmentVoice` (assign/clear, marks dirty); `addAttachment` gained an
  optional `voiceId`. `songVoicesProvider` family.
- UI: new **Voices** tab in the song detail (tab count 4→5) — `song_voices_tab.dart`:
  add via a preset sheet (SATB+) or custom name, rename, delete-with-confirm,
  drag-reorder (`ReorderableListView` + drag handle), per-voice file count.
  The **Files** tab now groups attachments under per-voice headers (+ "All
  voices" for unassigned) when the song has voices, and each file row gets a
  voice-assignment popup (checked current voice / All voices). Composite
  `joinSemantics` labels on the voice cards/headers. l10n DE/EN (plural-aware
  file counts). `flutter analyze` clean, **349 tests**.
- Divisi follow-up: the preset sheet now offers quick "1 / 2" split buttons per
  section (`divisiVoiceName` → "Bass 1"/"Bass 2"); divisi are independent
  voices in the flat model (no schema change), so each sub-voice scopes its own
  files. A true indented parent→child hierarchy would need a `parentId` column
  (migration) and is deferred. **351 tests**.

**Choir-voices divisi as section→parts (schema v2) ✅ (2026-06-07, session 16)**
- Reworked divisi into a real **section → equal parts** model per user feedback:
  Bass 1 / Bass 2 are equal members of the Bass *section* (distinguished by
  range, not rank), they share the section's material and each adds the notes
  they're responsible for; the choir director gets a grouped overview. Schema
  bumped to **v2**: `song_voices.parentId` (null = section, else divisi part of
  that section) via an incremental `addColumn` migration (tester data survives;
  full-reset kept only as a fallback for other version jumps). build_runner ran.
- Pure `song_voices.dart`: added `buildVoiceGroups` (flat position-ordered
  voices → ordered `VoiceGroup`s = section + its parts; orphans whose section
  was deleted / a part-of-a-part fall back to being their own section). `addVoice`
  gained `parentId`; `deleteVoice` now **cascades** (deleting a section soft-
  deletes its parts too) and frees the files of every removed voice.
- Voices tab rebuilt: section cards (drag-reorder) each with a "split into two"
  / "add a part" (arbitrary count) / rename / cascade-delete menu, parts listed
  indented underneath with their own rename/delete and file count; section shows
  a "shared files" count when divided.
- Files tab grouping is now hierarchical (section header + shared files, then
  each part indented with its own files, then "All voices"); the per-file assign
  popup lists sections with indented parts.
- +`buildVoiceGroups`/divisi pure tests and a new in-memory drift repo test
  (`song_voices_repository_test.dart`: add section+parts, cascade delete frees
  files, single-part delete, reorder). l10n DE/EN (section/part/split/add-part,
  plural shared-file counts). `flutter analyze` clean, **359 tests**.

**Offline attachment caching ✅ (2026-06-07, session 15)**
- Phase 8 — no schema change; reuses `song_attachments.localPath`/`remoteUrl`
  (a remote attachment with an existing local copy = "cached"). Pure
  `core/cache/attachment_cache.dart`: `attachmentCacheState`
  (localFile/cached/downloadable/unavailable from localPath + remoteUrl +
  whether the file still exists), `isCacheableUrl` (http/https only),
  `cacheFileName` (sanitized id + URL extension, drops query strings/bad exts)
  and `formatCacheSize`. +14 tests.
- `features/songs/data/attachment_cache_service.dart` (`AttachmentCacheService`,
  injectable `http.Client`): `cache` (GET the URL → write under
  `documents/attachment_cache/` → record `localPath`+size; swallows
  network/IO errors to `false`), `evict` (delete file, clear the pointer, keep
  the URL), `totalSize` and `clearAll`. Repo gained `setAttachmentCache`
  (localPath/size, not a content edit so not marked dirty) and
  `cachedAttachmentsUnder(prefix)`.
- UI: a per-attachment `_AttachmentCacheControl` in the attachments tab
  (download button for remote-uncached, evict for cached, busy spinner; nothing
  for picked local files) and an Offline-cache card in settings (current size +
  Clear). l10n DE/EN. `flutter analyze` clean, **334 tests**.

**"Replay intro" settings entry ✅ (2026-06-07, session 15)**
- Phase 8 — no schema change, no new logic. A Help card on the profile/settings
  screen with a "Replay intro" tile that calls the existing
  `resetOnboarding()`; `app.dart`'s gate then shows the onboarding flow again.
  l10n DE/EN. `flutter analyze` clean, **320 tests**.

**Semantics labels on the remaining lists ✅ (2026-06-07, session 15)**
- Phase 10 screen-reader pass — no schema change, no new logic (reuses the
  already-tested `joinSemantics`). The events, setlists, rehearsals and polls
  list tiles now wrap their title/subtitle/count text in
  `Semantics(label: joinSemantics([...]))` + `ExcludeSemantics`, so each card
  announces as one coherent phrase instead of several nodes; the per-tile
  delete `IconButton`s keep their own tooltips (= labels). The rehearsal tile's
  done/total badge is folded into the label and excluded from the visual node.
  `flutter analyze` clean, **320 tests**.

**Security / biometric app lock ✅ (2026-06-07, session 15)**
- Phase 8 settings slice — no schema change; `local_auth` was already a
  dependency. Pure `core/security/app_lock_settings.dart`: `AppLockSettings`
  (enabled + graceSeconds, copyWith/equality/isDefault), `clampLockGrace`
  (snaps a stored value to the nearest offered option), and the grace maths —
  `shouldLockOnResume` (lock only when on *and* away time ≥ grace; negative
  clock-skew durations ignored) + `shouldLockOnLaunch`. +13 tests.
- `app_lock_provider.dart`: prefs-backed `AsyncNotifier` (setEnabled /
  setGraceSeconds) mirroring the accessibility pattern. `lock_controller.dart`:
  a tiny runtime `Notifier<bool>` (locked?) the gate drives. `biometric_auth.dart`:
  thin `LocalAuthentication` wrapper (device-credential fallback, not
  biometric-only; swallows plugin exceptions to `false`) + `biometricAuthProvider`
  and a `biometricAvailableProvider` (`isDeviceSupported`) that gates the toggle.
- `app_lock_gate.dart` (`AppLockGate`, wraps the content in `app.dart`'s builder
  after the onboarding gate): a `WidgetsBindingObserver` that records the
  backgrounded time on paused/hidden and re-locks on resume via
  `shouldLockOnResume`; locks on cold launch; auto-prompts once when the lock
  appears (no loop after a cancel — the lock screen's Unlock button retries),
  and suppresses lifecycle churn while the system prompt is up.
- Profile `_SecurityCard`: an App-lock switch (disabled with a hint when the
  device has no biometrics/passcode; enabling first authenticates) and a
  grace-period chip row (Immediately / 1 / 5 / 15 min). l10n DE/EN
  (plural-aware minutes). `flutter analyze` clean, **320 tests**.

**Onboarding + profile setup ✅ (2026-06-07, session 14)**
- Phase 8 — no schema change. Pure `core/profile/profile_settings.dart`:
  `ProfileSettings` (displayName + onboardingComplete, copyWith/equality) +
  `normalizeDisplayName` (trim, collapse whitespace, cap 40). +6 tests.
  `profile_settings_provider.dart`: prefs-backed `AsyncNotifier` mirroring the
  ThemeSettings pattern (`setDisplayName`, `completeOnboarding`,
  `resetOnboarding`). +3 provider tests (persist + reload + blank-clears).
- `features/onboarding/onboarding_screen.dart`: a PageView of three intro
  slides (gradient badge + GradientText + body, reduce-motion-aware paging)
  then an optional name step; Skip and Next/Get-started. Finishing flips
  `onboardingComplete`.
- Gate in `app.dart`'s `MaterialApp.router` builder (no router-redirect
  surgery): while prefs load it shows the bare gradient (brief splash), then
  the onboarding flow until complete, then the app. Profile screen gained a
  header card (gradient avatar with initial, name, inline edit dialog). l10n
  DE/EN. `flutter analyze` clean, **307 tests**.

**Full-database backup & restore ✅ (2026-06-07, session 14)**
- Phase 8 — completes the Backup/restore line; no schema change. Pure
  `core/backup/db_backup_codec.dart`: `encodeDbBackup`/`decodeDbBackup` over a
  `{table → rows}` map (typed envelope with `formatVersion` + `schemaVersion`;
  rejects foreign files; byte-blobs future-proofed via base64). +4 tests.
- `db/db_backup.dart` `DatabaseBackup`: dumps **every** table generically with
  `SELECT *` over `AppDatabase.allTables` (no per-table mapping — stays correct
  as tables are added), and `restore` clears + re-inserts each row via
  `INSERT OR REPLACE` in one transaction (all-or-nothing). `isCompatible` guards
  the schema version. +3 integration tests on an in-memory drift DB
  (export → wipe → restore round-trips real rows; restore replaces, not merges).
- Profile "Backup & restore" card gained "Full backup (all data)" (shares a
  `…-full-backup.json`) and "Restore full backup" (file pick → decode →
  version guard → destructive confirm → restore, with snackbars). Coexists with
  the song-only library backup. l10n DE/EN (plural-aware). `flutter analyze`
  clean, **298 tests**.

**Semantics audit (charts / sliders / list items) ✅ (2026-06-07, session 14)**
- Phase 10 screen-reader pass — no schema change. Pure
  `core/accessibility/semantic_labels.dart`: `joinSemantics` (comma-joins
  non-empty fragments) + `barChartSummary` (total/peak/active-bar count,
  ignoring empty bars). +5 tests.
- Song list & grid cards: title/artist/key/BPM/genre now announce as one
  `joinSemantics` phrase (the visual pieces wrapped in `ExcludeSemantics`); the
  grid card's favorite button — previously an unlabeled `InkWell` — got a
  proper `Semantics(button, label)`.
- Progress charts: each fl_chart bar chart (canvas-only, invisible to a screen
  reader) is wrapped in `Semantics(excludeSemantics)` with a spoken summary
  built from `barChartSummary` (new `a11yChartSummary`/`a11yChartEmpty` l10n,
  DE/EN, placeholder-typed).
- Sliders: `semanticFormatterCallback` added to the stage auto-scroll sliders
  (px/s · timer · BPM), the metronome tempo and the accessibility text-size
  slider, so TalkBack/VoiceOver speak the value, not a bare number.
- `flutter analyze` clean, **291 tests**.

**Route transitions ✅ (2026-06-07, session 14)**
- Phase 10 — completes the Animations line; no schema change. New
  `core/routing/app_transitions.dart`: pure `appTransitionPage` (takes
  `reduceMotion` + a `LocalKey`, no `BuildContext`/`GoRouterState`, so it's
  unit-testable) → a `CustomTransitionPage` that's instant under reduce motion,
  otherwise a 240ms fade + slight upward slide (a plain cross-fade for
  `fullscreen` routes). +3 tests.
- `app_router.dart`: every **pushed** route now goes through a thin `_appPage`
  wrapper (reads `MediaQuery.disableAnimations` + `state.pageKey`, delegates to
  the helper); the four tab-root routes keep the default page since tab switches
  are an indexed-stack, not a push. Stage Mode / loop player / setlist runner
  use the fullscreen cross-fade. `flutter analyze` clean, **286 tests**.

**Library backup & restore ✅ (2026-06-07, session 14)**
- Phase 8 (first slice) — no schema change. Pure
  `features/songs/data/library_backup.dart` (no deps): `SongBackup` (the
  user-content columns of `songs`, dropping sync/workspace bookkeeping),
  `encodeLibraryBackup` (pretty JSON with `type`/`version`/`exportedAt`/`songs`)
  and `decodeLibraryBackup` (rejects non-backup files via `FormatException`;
  tolerantly skips untitled/garbage entries; coerces stringy numbers). +5 tests.
- `library_backup_io.dart`: `songToBackup` + `shareLibraryBackup` (writes
  `songsetcentral-backup.json` to temp, shares it). `SongRepository.restoreSongs`
  inserts each backup song as a **new** row in a txn (additive — never
  overwrites/deletes, safe to run twice), returns the count.
- New "Backup & restore" card on the Profile screen: export (disabled when the
  library is empty) + restore (file picker → decode → restore, with
  invalid-file and "{n} songs restored" snackbars). l10n DE/EN (plural-aware).
  `flutter analyze` clean, **283 tests**.

**App icons + splash ✅ (2026-06-07, session 14)**
- Phase 10 release prep. No graphics tool was available (no ImageMagick / rsvg /
  Inkscape / Pillow), so `tool/generate_icons.dart` (uses the `image` dev dep)
  draws the "Spotlight" brand mark (beamed note heads — see
  `assets/images/brand_mark.svg`) in a 24-unit space and renders three source
  PNGs: `app_icon.png` (1024², white mark on a diagonal violet→cyan gradient),
  `app_icon_foreground.png` (1024², transparent, mark inside the adaptive safe
  zone) and `splash_logo.png` (512², white mark on transparent). Strokes are
  stamped as dense filled circles so the beam stays solid + round-capped (no
  thick-line moiré).
- Ran `flutter_launcher_icons` (Android legacy + adaptive mipmaps over the
  `#0B0B16` background, iOS appiconset, alpha removed for iOS) and
  `flutter_native_splash:create` (dark `#0B0B16` splash with the centred logo,
  incl. Android-12 + dark variants). Regenerate any time via the three commands
  documented atop `tool/generate_icons.dart`.
- `flutter analyze` clean, **278 tests** (icons/splash are assets — no Dart
  logic change in `lib/`).

**Animations & transitions polish ✅ (2026-06-07, session 14)**
- Phase 10 — no schema change. New `core/widgets/motion.dart`: `motionEnabled`
  (a single check on `MediaQuery.disableAnimations`, which `app.dart` already
  feeds from both the OS *and* the in-app reduce-motion setting) plus a
  `MotionX` widget extension — `.entrance(context, {index})` (fade + slight
  upward slide, short capped stagger for small lists) and `.popIn(context)`
  (scale + fade for a FAB). Both return the widget untouched under reduce
  motion, so callers apply them unconditionally.
- Applied tastefully to non-recycled UI: the shared `EmptyState`, the practice
  studio cards (staggered), the setlist builder analysis card and the library
  FAB. (Recycled list items deliberately skipped to avoid re-animation on
  scroll; broader route-transition polish left for later.)
- +2 widget tests pin the reduce-motion contract (`.entrance`/`.popIn` are
  no-ops when animations are disabled, active otherwise). The core-widget
  `widget_test` wrapper now reduces motion so content assertions stay
  timer-free. `flutter analyze` clean, **278 tests**.

**MIDI export ✅ (2026-06-07, session 14)**
- Phase 3 export slice — no schema change. Pure `core/music/midi_export.dart`
  (no deps): a Standard MIDI File *writer* (counterpart to the read-only
  `midi_file.dart`). `pitchClassOf`, `chordIntervals` (triads + 6/7/maj7/9,
  case-aware so `M7`/`maj7` stay major vs `m7` minor), `chordToMidiNotes`
  (root-position triad + octave-down slash bass, de-duped, clamped 0–127),
  `buildChordMidi` (format-0 single track: tempo + optional name meta, each
  chord a sustained block for N beats, VLQ delta-times) and
  `songChordProToMidi` (walks the parsed ChordPro, skips comments/markers,
  null when no chords). +9 tests incl. a round-trip back through
  `MidiFileInfo.parse`.
- `features/songs/data/song_midi_export.dart`: `shareSongMidi` writes a temp
  `.mid` (BPM from the song, name = title) and opens the share sheet; returns
  false when there are no chords so the detail view shows a snackbar. New
  "Export MIDI (chords)" entry in the song detail overflow menu. l10n DE/EN.
  `flutter analyze` clean, **276 tests**.

**Setlist playback navigation ✅ (2026-06-07, session 14)**
- Phase 4 — no schema change. Pure `features/setlists/data/setlist_runner.dart`
  (no deps): `SetlistRunner` value type over the ordered song ids + current
  index — `SetlistRunner.from` (clamped start), `position` (1-based)/`total`,
  `currentSongId`, `hasNext`/`hasPrev`, immutable `next`/`prev`/`jumpTo`. +6 tests.
- `StageScreen` gained optional setlist hooks (`onPrevSong`/`onNextSong`,
  `setlistPosition`/`setlistTotal`): when running a setlist the top bar shows
  skip-back/skip-forward buttons (disabled at the edges) and a "pos / total"
  indicator. Single-song stage use is unchanged (hooks default null).
- `setlist_runner_screen.dart` (route `/collaborate/setlists/:id/run`, pushed
  above the shell via `_rootKey`): resolves the ordered song ids from
  `setlistItemsProvider`, holds the index, and renders a fresh `StageScreen`
  (keyed by song id, so scroll + pre-song key/capo/tempo reminder reset on each
  song). Launched from a new play action in the setlist builder app bar.
- l10n DE/EN (`stagePrevSong`/`stageNextSong`/`stageSetlistEmpty`/`setlistRun`).
  `flutter analyze` clean, **267 tests**.

**Loading/error states + icon-button semantics ✅ (2026-06-06, session 13)**
- Phase 10 polish — no schema change. Two shared widgets in
  `core/widgets/empty_state.dart`: `LoadingState` (centred spinner with an
  optional message + a `Semantics` live-region label so screen readers announce
  loading) and `ErrorState` (warning icon + localized title/message, optional
  retry — never surfaces raw `'$e'` exception text). Both now back **every**
  `AsyncValue.when` across songs/practice/events/setlists/rehearsals/polls
  (~21 call sites, incl. Scaffold/Padding-wrapped variants + the loop player's
  ready gate). Generic l10n `common*` keys (DE/EN).
- Screen-reader semantics: swept all icon-only buttons (25 sites) and added
  `tooltip:` labels (Flutter surfaces tooltips as semantics labels) via a new
  reusable `a11y*` l10n set (close/clear/remove/delete/edit/add/increase/
  decrease/transpose/favorite/play/pause/difficulty). Stage's `_roundButton`
  gained a required tooltip param. analyze clean, **261 tests**.

**Accessibility pass (font / text scale / contrast / motion) ✅ (2026-06-06, session 13)**
- Phase 10 — no schema change. Pure `core/accessibility/accessibility_settings.dart`
  (no Flutter deps): `AccessibilitySettings` value type (readableFont, textScale,
  highContrast, reduceMotion) with `copyWith`/equality/`isDefault`, plus
  `clampTextScale` (0.85–1.6, NaN-safe) and `textScaleLabel` (→ "115%"). +10 tests.
- `accessibility_settings_provider.dart`: prefs-backed `AsyncNotifier` (mirrors
  `ThemeSettings`) with per-field setters + `reset`.
- Applied app-wide: `AppTheme.light/dark` gain `readableFont` (swaps Plus Jakarta
  Sans → Lexend) and `highContrast` (pushes foregrounds to pure black/white,
  strengthens muted text + borders, syncs `onSurface`). `app.dart` watches the
  settings, parametrises both themes and wraps the builder in a `MediaQuery`
  override (`textScaler` + `disableAnimations` for reduce-motion).
- Profile screen: a new Accessibility card (text-size slider with % label,
  readable-font / high-contrast / reduce-motion switches, Reset when non-default).
  l10n DE/EN. analyze clean, **261 tests**.

**Structured tab editor ✅ (2026-06-06, session 13)**
- Phase 2 — completes the "Tab editor / dynamics / repeats / jumps" line; no
  schema change. Pure `core/music/tab.dart` (no deps): `renderTab` (a
  string×column fret grid → width-aligned ASCII so multi-digit frets stay
  vertically lined up) + `wrapTabChordPro` (wraps in `{start_of_tab}…
  {end_of_tab}`, optional label). +7 tests, incl. a round-trip back through the
  ChordPro parser into a verbatim tab section.
- `features/songs/widgets/tab_builder_screen.dart`: a tuning chip selector
  (guitar/drop-D/bass/ukulele/violin, chromatic excluded), an optional label
  field, a horizontally scrollable fret grid (tap a cell to select; bottom
  keypad 0–9 with two-digit entry, ±1 steppers up to fret 24, eraser),
  add/remove column, and a live ASCII preview. Returns the ChordPro block via
  `Navigator.pop`; the editor splices it in as its own block.
- Wired into the ChordPro editor quick-insert toolbar (a "Tab" chip opens the
  builder). l10n DE/EN. analyze clean, **251 tests**.

**Dynamics / repeats / jumps markup ✅ (2026-06-06, session 13)**
- Phase 2 performance markup — no schema change. Pure
  `core/music/performance_markup.dart` (no deps): `PerformanceMarkerKind`
  (dynamics/repeat/jump) + `PerformanceMarker` value type +
  `performanceMarkerFromDirective` mapping directive-based markers to typed,
  styled badges: `{dynamic: mf}`, `{repeat: 2}` (normalizes `2`/`x2`/`2x` →
  "× 2"), `{jump: …}` and shorthands `{coda}`/`{segno}`/`{fine}`/`{tocoda}`/
  `{dc}`/`{ds}` (with optional "al Fine"/"al Coda"). +11 tests.
- ChordPro engine: `ChordProLine` gains a typed `marker` (+`isMarker`,
  `ChordProLine.marker`); the parser intercepts these directives *before* the
  document-directive fallback so a real `{capo: 2}` still lands in `directives`;
  `rawText` round-trips a marker to its directive; `_mapChords` (transpose /
  Nashville) passes markers through untouched.
- Rendering: `ChordProView` shows markers as pill badges coloured by kind
  (dynamics=secondary, repeat=tertiary, jump=primary; stage-accent in Stage
  Mode), font-scaled. Monospace/PDF export prints the marker label
  (`renderLineMonospace`). Editor quick-insert toolbar gains Dynamics/Repeat/
  Jump chips (insert on their own line). l10n DE/EN. analyze clean, **244 tests**.

**Live-feedback intonation trainer ✅ (2026-06-06, session 13)**
- Phase 5 live-feedback slice on the existing YIN pitch detection — no schema
  change. Pure `features/practice/data/intonation_trainer.dart` (no deps):
  `IntonationGrade` + `gradeCents` (flat/slightly/in-tune bands, configurable
  tolerance), `centsToTarget` (signed cents to a *chosen* target MIDI note, not
  the nearest note), `isAttemptAtTarget` (±150¢ gate so stray notes don't tank
  the score), `intonationScore` (0–100 from mean-abs cents over a run) and
  `inTuneRatio`. +15 tests.
- `intonation_trainer_screen.dart` (route `/practice/intonation`): mics via the
  same `record` + `pitch_detector_dart` plumbing as the tuner. A ± semitone
  target-note stepper (C2–C6), a big detected-note readout coloured by grade
  (tertiary/primary/error), a higher/lower/spot-on hint with arrows, a ±50¢
  needle gauge, and a rolling "Hold steady" card (live accuracy score +
  in-tune % over the last ~48 samples, reset action in the app bar). Reached
  from a new Target card in the practice studio.
- l10n DE/EN (`intonation*`). `flutter analyze` clean, **233 tests**.
- Next Phase 5 candidates: rhythm/onset live feedback, stem separation (AI),
  AI practice-plan generator; true time-stretch/EQ + smart-loop hard-spot need DSP.

**Metronome count-in ✅ (2026-06-06, session 12)**
- Phase 5 audio-engine slice. Pure `core/audio/metronome_schedule.dart`
  (`countInBeats`, `planBeat` → classifies each scheduled beat as count-in vs
  musical, with accent + countdown), +5 tests. `MetronomeEngine` refactored to
  plan every beat through it and gained `start({int countInBeats})` plus
  `isCountingIn`/`countInRemaining`; the bar restarts cleanly after the lead-in.
- Metronome screen: an off/1-bar/2-bar count-in selector (`metronomeCountInBarsProvider`)
  and a big lead-in countdown shown in place of the beat dots. Count-in is
  opt-in (default 0) so the speed trainer is unaffected. l10n DE/EN. analyze
  clean, **218 tests**.

**A/B loop player ✅ (2026-06-06, session 12)**
- Phase 5 loop mode on the existing `loop_markers` table — no schema change.
  Pure `features/practice/data/loop_logic.dart` (no deps): `LoopRegion`,
  `clampMs`, `normalizeRegion` (orders A<B, clamps to track, enforces a 200ms
  min), `loopSeekTarget` (seek-back decision at the loop end) and
  `formatLoopClock` (m:ss.t). +9 tests.
- `LoopRepository` (offline-first on `loop_markers`): `watchForSong`,
  `addMarker`, soft `deleteMarker` + `songLoopsProvider` family.
- `loop_player_screen.dart` (route `/songs/:id/loop`, pushed above the shell,
  audio path via `extra`): wraps audio_waveforms' `PlayerController` — scrubbable
  waveform, play/pause, A/B markers set at the play head, hands-free looping
  (position stream → `loopSeekTarget` → `seekTo`), a slow-down speed selector
  (50–100%, `setRate`) and a saved-loops list (tap to load, delete). Opened from
  a repeat icon on each local audio attachment in the song detail.
- l10n DE/EN (`loop*`). `flutter analyze` clean, **213 tests**.
- Next Phase 5: smart-loop hard-spot detection (needs audio analysis), audio
  engine (count-in / true time-stretch / EQ).

**Gamification badges + weekly goal ✅ (2026-06-06, session 12)**
- Phase 5 gamification expansion — no schema change (reuses `practice_sessions`
  aggregates + the persisted `practice_gamification` high-water marks). Pure
  `features/practice/data/achievements.dart`: an 11-badge catalog across
  sessions/streak/time/level/songs categories with `earnedBadgeIds`,
  `badgeProgress`, `weeklyGoalProgress`/`weeklyGoalMet`. Every criterion is
  monotonic (totals only grow; `longestStreak`/`level` are high-water marks) so
  badges are recomputed live — no persistence/merge, no migration. +10 tests.
- `PracticeRepository.watchAggregate` (SQL count/sum/distinct over sessions) +
  `practiceAggregateProvider`. `gamification_providers.dart`: `badgeStatsProvider`
  (combines aggregate + gamification row) and a prefs-backed `weeklyGoalProvider`
  (default 120 min) + `setWeeklyGoalMinutes`.
- `achievements_screen.dart` (route `/practice/achievements`): a weekly-goal
  card (this-week minutes vs editable target, progress bar turns success-green
  when met, remaining-minutes hint) and the badge wall (earned = brand-gradient
  icon + check; locked = lock icon + progress bar). Reached by tapping the
  level card in the practice studio (now shows an award affordance).
- l10n DE/EN (badge names/descriptions, goal strings). `flutter analyze` clean,
  **204 tests**.
- Next Phase 5 candidates: Loop-Mode A/B (`loop_markers`), audio engine
  (count-in/time-stretch/EQ). Leaderboards need Phase-6 workspaces.

**Progress analysis / charts ✅ (2026-06-06, session 12)**
- Phase 5 progress analysis on the existing `practice_sessions` — no schema
  change. Pure `features/practice/data/progress_analysis.dart` (no deps):
  `dailyTotals`/`weeklyTotals` (zero-filled, gap-free, oldest-first buckets so
  the charts keep a stable x-axis), `averageScore` (clamped success-rate mean,
  null when no scored sessions), `songTotals` (per-song practice time +
  session count, highest first, skips unattributed/free sessions) and
  `activePracticeDays`. Builds on the pure `practice_stats` helpers. +12 tests.
- `progress_screen.dart` (route `/practice/progress`, ConsumerWidget on
  `recentPracticeSessionsProvider`): a 2×2 stat grid (total time, sessions,
  active days, success rate), two fl_chart bar charts (last-14-days +
  weekly-minutes, brand-gradient bars, sparse axis labels, tap tooltips), and a
  "Most practised" card (top-5 songs by time with proportion bars + session
  counts, titles resolved via `songsStreamProvider`). Empty state when no
  sessions. Reachable from a new card in the practice studio.
- All values come from the pure helpers; nothing hardcoded (AppTokens/palette,
  brand gradient). l10n DE/EN added (`progress*`, plural-aware session counts).
  `flutter analyze` clean, **194 tests**.
- Next Phase 5 candidates: Loop-Mode A/B (`loop_markers`), gamification
  badges/weekly goals, audio engine (count-in/time-stretch/EQ).

**Availability polls ✅ (2026-06-06, session 11)**
- New `features/polls/` (Phase 7, Doodle-style) on the existing
  `availability_polls` + `availability_responses` tables — no schema change.
- Pure `data/availability_poll.dart`: `PollOption` (stable id + datetime),
  `encode/decodePollOptions` (`optionsJson` array), `encode/decodeAnswers`
  (`answersJson` optionId→vote map, malformed-safe), `OptionTally` (yes/maybe/no
  + `score` = 2·yes+maybe), `tallyPoll` (keeps empty options, ignores votes for
  removed ones) and `bestOptionIds` (all dates tied for the top). +9 tests.
- `PollRepository` (offline-first): watch/create/delete polls; `watchResponses`
  (tally) + `watchMyResponse`; `setMyVote` upserts the local user's single
  answers row and merges the option→vote map. Single `localUser` until Phase 6.
- Screens: `polls_screen.dart` (list with date/response counts, delete-confirm,
  FAB), `poll_create_screen.dart` (title + add/sort/remove candidate dates,
  save needs a title + ≥1 date, then `pushReplacement` to the detail),
  `poll_detail_screen.dart` (per-date yes/maybe/no `SegmentedButton`, live tally
  line, ⭐ "best" highlight from `bestOptionIds`). Routes under
  `/collaborate/polls` (+`/new`, `/:id`); Collaborate app-bar icon added.
- l10n DE/EN (plural-aware date/response counts). `flutter analyze` clean,
  **182 tests**.
- Next Phase 7 candidates: richer rehearsal follow-up, task assignees (need
  Phase-6 workspaces). Phase-7 feature set is otherwise complete bar the
  backend-dependent bits (Google two-way sync / ICS subscribe URL).

**Rehearsal planning ✅ (2026-06-06, session 11)**
- New `features/rehearsals/` feature (Phase 7), built on the existing
  `rehearsals` + `workspace_tasks` tables — no schema change.
- Pure `data/rehearsal_plan.dart` (`RehearsalProgress`, `rehearsalProgress`,
  `isTaskDone`, `toggledTaskStatus`) — dependency-free completion maths. +6 tests.
- `RehearsalRepository` (offline-first): watch/create/update/delete rehearsals
  (title, schedule, agenda, goals, follow-up) plus the song selection and
  to-dos stored as `workspace_tasks` scoped by `rehearsalId` — a task carrying a
  `songId` is a repertoire item, one without is a plain to-do. `addSong`,
  `addTask`, `setTaskStatus`, `removeTask`; delete also tidies the rehearsal's
  tasks. Family providers for rehearsal + tasks.
- `rehearsals_screen.dart`: list (schedule subtitle + done/total chip), create
  FAB, delete-with-confirm. Reachable from the Collaborate app bar
  (`/collaborate/rehearsals`) next to setlists/events.
- `rehearsal_detail_screen.dart`: header (title + full date), a PLAN card
  (agenda/goals/follow-up display with empty hint), and a combined tasks card —
  REPERTOIRE (multi-select song picker, check-off, swipe/× remove) + TO-DOS
  (inline add field, check-off, remove) with a live progress bar from the pure
  helper. `rehearsal_edit_screen.dart`: full-screen form (title, date+time
  picker, agenda/goals/follow-up multiline).
- l10n DE/EN. `flutter analyze` clean, **173 tests** (repos follow the untested
  events/setlists pattern; pure plan logic covered).
- Next Phase 7 candidates: availability polls, richer rehearsal follow-up,
  task assignees (needs Phase-6 workspaces).

**ICS calendar export ✅ (2026-06-06, session 10)**
- Pure `core/calendar/ics.dart` (RFC 5545, no Flutter/drift deps): `IcsEvent`
  value type, `buildIcsCalendar` (VCALENDAR/VEVENT, CRLF, UTC `DTSTART`/`DTEND`
  with a 1h default block), `formatIcsUtc`, `escapeIcsText` (`,;\` + newlines),
  `foldIcsLine` (75-octet folding on code-point boundaries — umlaut-safe) and
  `joinDescriptionLines`. +13 tests.
- `features/events/data/event_calendar_export.dart`: maps `Event` → `IcsEvent`
  and writes a temp `.ics` shared via share_plus (`text/calendar`). Event detail
  gains an "Add to calendar" action (LOCATION field + localized logistics
  DESCRIPTION); the calendar screen gains "Export calendar (.ics)" for all
  events. l10n DE/EN. analyze clean, **167 tests**.

**Event detail + RSVP + setlist linking ✅ (2026-06-06, session 10)**
- `features/events/event_detail_screen.dart`: opens from a calendar tile
  (`/collaborate/events/:id`). Header card (type badge, title, date + optional
  end time), **RSVP** segmented control (yes/maybe/no) for the local user, a
  **logistics** card that lists only the filled fields (location, meeting point,
  contact, dress code, equipment, travel, parking, catering, notes — each with
  an icon) and a **setlists** card listing the event's setlists with attach /
  create-new / detach actions. Delete (with confirm) cancels the reminder.
- `event_edit_screen.dart`: full-screen edit form (title, type dropdown,
  start/end date+time pickers, all logistics text fields). Save writes through
  `EventsRepository.updateEvent` (empty → null) and reschedules the 24h-before
  reminder for the (possibly moved) start.
- Repos: `EventsRepository` gains `watchEvent`, `updateEvent`, `watchMyRsvp`,
  `setRsvp` (upsert, single `localUser` until Phase 6 auth) + `eventProvider`/
  `myRsvpProvider`. `SetlistRepository` gains `watchSetlistsForEvent`/`setEvent`
  (uses the existing `setlists.eventId`) + `setlistsForEventProvider`. No schema
  change. l10n DE/EN added. `flutter analyze` clean, **154 tests** still green
  (repos follow the untested events/setlist pattern).
- Next Phase 7 candidates: rehearsal planning, task management, availability
  polls, calendar (ICS) integration.

**Setlist run-sheet PDF export ✅ (2026-06-06, session 9)**
- Pure `features/setlists/data/run_sheet.dart` (`buildRunSheet` → numbered
  `RunSheetRow`s with a cumulative stage clock: prior song lengths + a
  changeover buffer before each song; unknown durations count as 0). +5 tests.
- `data/setlist_export.dart` (pdf/printing, built-in fonts = offline):
  `buildRunSheetPdf`/`shareSetlistRunSheet` render a title block with totals
  (song count, runtime, changeover) and a numbered table — cue time, title +
  artist, key, BPM, length — with inline "distant key change" markers from
  `analyzeSetlist`. Export icon in the builder app bar (only when non-empty).
- l10n DE/EN (`setlistExportRunSheet`). analyze clean, **154 tests**.

**Setlist Builder UI ✅ (2026-06-06, session 9)**
- New `features/setlists/` feature surfaces the Smart-Setlist analysis engine
  (Phase 7). `SetlistRepository` (offline-first, on `setlists`/`setlist_items`):
  watch/create/rename/delete setlists, add songs, soft-remove items, drag
  `reorderItems` (rewrites `position` in a txn) + family providers.
- `setlists_screen.dart`: list of setlists (song-count subtitle), create FAB,
  swipe-free delete with confirm. Reachable from the Collaborate app bar
  (`/collaborate/setlists`) next to the events calendar.
- `setlist_builder_screen.dart`: per-setlist builder. Multi-select song picker
  (bottom sheet, searchable, numbered selection), `ReorderableListView` running
  order with drag handles + per-row remove, and a live **analysis card**:
  runtime (play + changeover), song count, changeover total, a dependency-free
  inline tempo-curve bar chart, smooth-vs-awkward key-flow summary, and an
  inline warning under any song whose following transition is an awkward jump.
  All values come straight from `analyzeSetlist`; nothing hardcoded.
- l10n DE/EN added (plural-aware song/jump counts, runtime labels). No schema
  change. `flutter analyze` clean, **149 tests** still green (analysis engine
  already covered; repository follows the untested `EventsRepository` pattern).
- Next Phase 7 candidates: event detail + RSVP, attach a setlist to an event,
  setlist run-sheet PDF export, rehearsal planning.

**Stage pre-song performance helper ✅ (2026-06-06, session 8)**
- `stage_screen.dart`: a dismissible "Up next" overlay shown on open with the
  sounding key (transpose-aware via `Chord.transpose`), a capo suggestion
  (`capoSuggestion`) and the tempo — all from existing song metadata, no schema
  change. Renders nothing when a song has neither key nor BPM. l10n DE/EN added.
  Changeover notes (which need a new field) remain for a later schema bump.

**Smart-Setlist analysis engine ✅ (2026-06-06, session 8)**
- Pure `core/music/setlist_analysis.dart` (Phase 7 logic, no deps):
  `circleOfFifthsPosition` (minor → relative major), `keyFifthsDistance` (0–6),
  and `analyzeSetlist` → `SetlistAnalysis` (song count, play seconds, changeover
  buffer + total, BPM/energy curve, per-transition `KeyJump`s with awkward
  flags). Reuses `Chord.tryParse`. +16 tests. Awaits the setlist-builder UI to
  surface it (Phase 7).

**Speed trainer ✅ (2026-06-06, session 8)**
- Pure `data/speed_ramp.dart` (`speedRampTotalSteps`/`speedRampBpm`/
  `speedRampComplete`, up or down, target-clamped). `speed_trainer_screen.dart`
  (route `/practice/speed`, card in the studio) drives the existing
  `MetronomeEngine`, counting bars off its beat callbacks and bumping the tempo
  every N bars until the target is reached. +10 tests.

**Tuner instrument presets ✅ (2026-06-06, session 8)**
- Pure `core/music/instrument_tuning.dart`: `InstrumentTuning`/`TuningString`
  value types, built-in presets (chromatic, guitar, guitar Drop-D, bass,
  ukulele, violin) and `nearestString` (snaps a detected pitch to the closest
  target string + cents deviation). Tuner screen gains a horizontal chip
  selector; in a string preset the big readout shows the string label and the
  needle/cents are relative to that string. l10n DE/EN names added. +8 tests.

**Gamification engine (XP / level / streak) ✅ (2026-06-06, session 8)**
- Pure `data/gamification_logic.dart`: `sessionXp` (5 XP completion bonus + 1/min),
  flat 100-XP/level curve (`levelForXp`/`xpIntoCurrentLevel`/`levelProgress`),
  and `applySessionToState` (day-granular streak: same day = hold, next day = +1,
  gap = reset to 1; tracks longest).
- `GamificationRepository` (single local user row, upsert in a txn) advances the
  `PracticeGamification` state on every saved session — wired into the session
  runner's save flow. Practice studio shows a level card (XP progress bar) and
  the streak now reads from the authoritative gamification row.
- **115 unit tests** (+10), `flutter analyze` clean. Next gamification bits:
  badges/achievements, weekly goals, optional leaderboards.

**Practice session runner ✅ (2026-06-06, session 8)**
- **Phase 5 session runner** (`features/practice`): a stopwatch-based session
  screen (`practice_session_screen.dart`, route `/practice/session`, accepts an
  optional `?songId=`) — start/pause/resume, then finish (with an optional note)
  or discard. Finishing writes a row to `practice_sessions` via the new
  `PracticeRepository` (`data/practice_repository.dart`: `watchRecentSessions`,
  `logSession`, `deleteSession` + providers).
- **Practice studio rebuilt** (`practice_screen.dart`): a "Start a session" card
  on top, the metronome/tuner tools, then a history block — this-week total +
  day-streak stat tiles and a swipe-free recent-sessions list (per-row delete).
- **Pure stats** in `data/practice_stats.dart` (no deps, fully tested):
  `formatPracticeDuration`, `formatTimerClock`, `totalPracticeSeconds`,
  `startOfDay`/`startOfWeek`, `practiceSecondsSince`, `practiceStreakDays`
  (with a yesterday grace day). These also seed the upcoming gamification +
  progress-analysis features.
- **105 unit tests** (+18), `flutter analyze` clean. l10n DE/EN extended
  (generic `cancel`/`save` + `practiceSession*` keys).
- Not wired into song detail yet (cross-branch nav under `StatefulShellRoute`
  needs care) — the `songId` route param is ready for that later.

**Tuner + Phase 4 close-out ✅ (2026-06-06)**
- Built-in chromatic **Tuner** (`features/tuner`): pure `core/music/pitch.dart`
  (freq → note/octave/±cents, configurable A4) + mic/YIN screen with a ±50¢
  needle, wired into the practice studio. Fixed a metronome route bug
  (`/metronome` → `/practice/metronome`).
- **BPM-synced auto-scroll** in Stage Mode — completes the manual/timed/BPM
  trio; tempo pre-seeded from `song.bpm`. Pure `stageScrollSpeed` covers it.
- **Foot-pedal page-turn** in Stage Mode via HID key events (covers the common
  AirTurn/PageFlip/Coda pedals that present as keyboards, + external keyboards).
  Pure `pedalActionForKey`.
- **87 unit tests**, `flutter analyze` clean.
- **Remaining Phase 3/4 are blocked or heavy** (not deprioritised arbitrarily):
  Follow-the-Leader needs a configured Supabase realtime backend; AI audio
  import needs the task-oriented proxy server (Messages API can't take audio);
  setlist playback navigation needs the Phase 7 setlist runner; Guitar Pro is a
  proprietary binary format (high effort / low value). These can't be finished
  on-device without that infra.

**Notifications + active permissions ✅ (2026-06-06, session 7)**
Closed the gaps from session 6's audit (some pkgs were added but not yet called):
- `flutter_local_notifications` + `timezone` → `core/notifications/
  notification_service.dart`: self-init, permission-aware, schedules a 24h-before
  reminder on event create and cancels it on delete (wired in events screen).
  Scheduled via the absolute UTC instant (timezone-correct without a device-zone
  package); inexact alarms (no exact-alarm permission needed).
- `permission_handler` now actively used: camera grant gate before photo import,
  notification grant inside `NotificationService` (was wrapper-only before).
- Native permissions: AndroidManifest (mic/camera/BLE/notifications +
  RECEIVE_BOOT_COMPLETED) and Info.plist NS*UsageDescription (incl. Face ID).
- All `flutter analyze` clean; **73 tests passing**.

**Capability packages integrated ✅ (2026-06-05, session 6)**
Added & wired a curated set of packages across design/UX/perf/infra. All
`flutter analyze` clean; **61 unit tests passing** (9 new).
- **Audio:** `flutter_soloud` low-latency engine (`core/audio/audio_engine.dart`)
  + drift-corrected `MetronomeEngine` with in-memory synth clicks; Metronome
  screen at `/practice/metronome`. `audio_waveforms` inline `WaveformPlayerView`
  on audio attachments.
- **Music UI:** `flutter_guitar_chord` diagram strip (`ChordDiagramsBar`) on a
  new chord-shape DB (`core/music/guitar_chords.dart`: open voicings + movable
  E/A barre generation) — toggle in song detail. `auto_size_text` in Stage
  title. `scrollable_positioned_list` `SectionedSheetView` (section-jump).
  `flutter_slidable` favorite/delete swipe on the song list.
- **Stage/perf:** `screen_brightness` boost toggle in Stage Mode;
  `flutter_displaymode` high-refresh init in `main`.
- **Events:** `table_calendar` calendar at `/collaborate/events` backed by a new
  `EventsRepository` on the existing `events` table.
- **Files:** `flutter_image_compress` on AI photo-import + image attachments;
  self-written SMF parser (`core/music/midi_file.dart`, no dep — `dart_midi`
  isn't null-safe) shows MIDI metadata on attachments.
- **Infra:** `talker_flutter` logging + route observer + in-app log viewer in
  Settings; `flutter_secure_storage` (encrypted Supabase session via
  `SecureLocalStorage`); `permission_handler` (`PermissionService`);
  `sentry_flutter` opt-in (DSN via dart-define); `home_widget` service
  (next-event push); `flutter_svg` brand mark in empty states;
  `freezed`+`json_serializable` (`SyncEnvelope` outbox model).
- **Deferred (need external config/native work):** push (FCM/OneSignal — backend
  + native config); `riverpod_lint`/`custom_lint` (not yet Riverpod-3.3
  compatible). Native permission strings DONE (AndroidManifest uses-permission
  for mic/camera/BLE/notifications; Info.plist NS*UsageDescription incl.
  Face ID). Remaining native TODO: home-widget native extensions (iOS widget
  target + Android AppWidgetProvider) — Dart side already degrades gracefully.

**AI import foundation + Stage Mode ✅ (2026-06-05, session 5)**
- AI client foundation (`core/ai/`): server-proxied, key never on device.
  `AiConfig` resolves a proxy URL + optional app token + model override from
  prefs/env (prefs win), default model `claude-opus-4-8`; feature stays disabled
  until an endpoint is set. Abstract `AiClient` + `AiCapability` + `AiException`
  + `AudioAnalysis`, with a `DisabledAiClient` null-object for the unconfigured
  case. `AnthropicProxyClient` is a thin Messages-API pass-through (image +
  document content blocks, adaptive-thinking ChordPro transcription prompt, pure
  tested request/response helpers); audio import is reported unsupported here
  (belongs on a future task-oriented endpoint). Providers in `ai_providers.dart`.
- Library import button became a menu: ChordPro/TXT file always, plus AI "Scan a
  photo" (camera on mobile, gallery on desktop) and AI "Import a PDF" when
  configured. Transcribed ChordPro flows through the existing `importChordPro`.
- **Proxy contract decision (user):** build it abstract — ship the thin Anthropic
  pass-through as the default concrete client now; task-oriented proxy endpoints
  can back the same `AiClient` later. Keep the feature disabled until a URL is set.
- Phase 4 Stage Mode (`features/songs/stage_screen.dart`): OLED-black, high-
  contrast, large adjustable type, tap-to-toggle controls, hands-free auto-scroll
  (Manual px/sec + Timed whole-sheet modes; pure `stageScrollSpeed` helper),
  wakelock + immersive full-screen. Route `/songs/:id/stage` pushed above the
  shell; launched from a presentation icon in the detail bar, carries transpose.
- Settings: an "AI assistant" card on the profile screen writes the proxy URL /
  optional token / model override to prefs and invalidates the AI providers, so
  the import menu lights up immediately (status pill shows active vs not).
- MusicXML import (`core/music/musicxml.dart`): pure `.musicxml`/`.xml`/`.mxl`
  → ChordPro converter (harmony + lyric/syllable handling, slash chords, zipped
  containers), wired into the library import menu. 9 tests.
- Pro two-column PDF export (`song_export.dart`): pure `balanceSections` splits
  sections into two balanced columns with a safe fallback to single-column;
  "Export PDF (2 columns)" in the detail menu. 5 tests.
- `flutter analyze` clean; **73 unit tests passing**.
- Next: AI audio import (needs task proxy), more import formats (PDF-text/
  MusicXML/Guitar Pro), pro multi-column PDF export; Phase 4 BT pedal + Follow
  the Leader + BPM-synced auto-scroll.

**Phase 3 started ✅ (2026-06-05, session 4)**
- ChordPro/TXT import: library toolbar action → file picker
  (.cho/.chopro/.chordpro/.crd/.pro/.txt) → `importChordPro` lifts
  title/artist/key/tempo from directives (file name = title fallback).
- Export (detail overflow menu): canonical `.cho` file via the share sheet,
  and a paginated single-column monospace chord-sheet PDF (built-in PDF fonts
  = offline) via `printing`.
- Pure helpers in `data/song_io.dart` (parse meta / serialize / monospace
  chord-over-lyric render / filename stem) — **11 new tests, 34 total**.
- `data/song_export.dart` wraps share_plus + pdf/printing.
- Next in Phase 3: AI import (Claude), PDF/photo/audio/MIDI/MusicXML import,
  pro multi-column PDF layouts.

**Phase 2 continued ✅ (2026-06-05, session 3)**
- Inline comments: Comments tab on the song detail view (`song_comments_tab`)
  backed by the `song_comments` table — add, resolve/reopen, delete; repo gains
  watch/add/setResolved/delete; tab bar made scrollable for the 4th tab.
- Verbatim tab rendering: `{sot}…{eot}` environments parse line-for-line
  (no chord splitting, blank lines kept) and render in a scrollable monospace
  block; added `ChordProLine.rawText`.
- Smart collections: dynamic library selector (All/Recent/Learning/Stage-ready)
  from recency + mastery — completes the last Phase 1 item.
- `flutter analyze` clean; **25 unit tests passing**. Phase 1 now fully done.

**Phase 1 finished + Phase 2 editor core ✅ (2026-06-05, session 2)**
- ChordPro editor (`widgets/chordpro_editor.dart`): quick-insert chips for chord
  brackets, comments and section labels (canonical English captions localized);
  segmented Edit/Preview toggle renders a live `ChordProView`.
- Library grid layout: list/grid toggle in the app bar + `SongGridCard`; grid
  uses a responsive max-extent delegate. Layout held in `songLayoutProvider`.
- Full-text search (`data/song_search.dart`): matches metadata + lyrics with
  ChordPro markup stripped (so plain-lyric queries hit), multi-term AND. 6 tests.
- Nashville Number System: `Chord.toNashville` + `ChordProDocument.toNashville`;
  detail-view toggle (key-aware, hides transpose when active). Capo suggestion
  helper picks the lowest open-shape fret for the sounding key, shown as a pill.
- All `flutter analyze` clean; **24 unit tests passing**. Pushed to main.
- Still open in Phase 1/2: smart collections; tab/notation editor; inline
  comments; real-time collaborative editing.

**Done — Phase 0 complete ✅**
- Project scaffold created (all 6 platforms), git initialized, remote added.
- Master plan written (this file).
- Full `pubspec.yaml` dependency set resolved.
- Feature-first directory structure scaffolded (core + db + 20 feature folders).
- "Spotlight" design system: `theme.dart` (light/dark/stage palettes, `AppPalette`
  extension), `styles/tokens.dart`, core widgets (GlassCard, AppButton, GradientText,
  EmptyState, GradientBackground).
- Offline-first drift DB: `SyncColumns` mixin + 26 tables (songs, versions, sections,
  attachments, voices, comments, tags, workspaces, members, chat, notifications,
  events, rsvps, setlists, documents, rehearsals, tasks, polls, practice, loops,
  plans, gamification). Code generated.
- l10n (de/en) wired with `context.l10n` helper.
- Supabase config + optional bootstrap (app fully works offline if unconfigured).
- go_router `StatefulShellRoute` with 4-tab bottom nav + 4 placeholder screens.
- `flutter analyze` = 0 issues, smoke test passing.

**Phase 1: Song Management — core slice done ✅ (2026-06-05)**
- `SongRepository` (drift) + Riverpod providers (list/search/sort/favorites, single
  song, sections, versions, attachments streams).
- ChordPro engine: `core/music/chord.dart` (parse + transpose) and
  `core/music/chordpro.dart` (document parser: inline chords, directives, bare
  section labels, blank-line splitting). 11 unit tests.
- Song library list (search, favorite filter, sort) with `SongCard` + FAB create.
- Song editor (full metadata + ChordPro body + difficulty stars).
- Song detail: per-instrument view toggle, live transpose, mastery accent,
  Sheet / Versions / Files tabs; versions create+activate+delete; attachments
  pick-file/add-link/open/delete.
- 14 tests passing, `flutter analyze` = 0 issues.

**Next up — finish Phase 1 then Phase 2 (editor)**
- Tags UI + filtering; manual sections editor; grid view; drift FTS search.
- Then Phase 2: live chord-over-lyrics editing with preview, Nashville numbers,
  real-time collaboration.

**Open questions for the user**
- Confirm brand/color direction ("Spotlight": violet→cyan, dark-first). Easy to change.
- ~~Supabase project~~: not needed any more; groups run their own server.
- AI: confirm Anthropic Claude as provider + that a server proxy is acceptable.
