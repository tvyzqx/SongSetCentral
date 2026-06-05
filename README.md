# SongSetCentral

The all-in-one platform for musicians, bands and choirs — songbook, practice
assistant, band/choir management, communication and event organization in one
app. It accompanies a piece of music through its full lifecycle:

**receive → practice → collaborate → rehearse → perform → reflect**

> Not an MVP. The full feature set is being built out in structured phases.
> See [`docs/PROJECT_PLAN.md`](docs/PROJECT_PLAN.md) for the master plan and
> live progress tracker.

## Tech stack

- **Flutter 3.41 / Dart 3.11**
- **State:** `flutter_riverpod` · **Routing:** `go_router`
- **Local DB (offline-first):** `drift` (SQLite) with a shared `SyncColumns` mixin
- **Sync:** `supabase_flutter` (multi-user) + WebDAV (single-user/own cloud)
- **Design system:** "Spotlight" — dark-first, glassmorphism, gradient accents
  (`google_fonts`, `lucide_icons`, `flutter_animate`, `fl_chart`)
- **AI:** Anthropic Claude (server-proxied)

## Architecture

Feature-first. `lib/core` holds cross-cutting concerns (theme, tokens, routing,
models, widgets, supabase, locale), `lib/db` the offline-first database, and
`lib/features/<name>` one folder per domain.

## Getting started

```bash
flutter pub get
dart run build_runner build      # generate drift code
flutter gen-l10n                 # generate localizations
flutter run
```

Optional sync backend (Supabase) via dart-define:

```bash
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

- **Bundle ID:** `app.tvelope.songsetcentral`
- **Platforms:** iOS, iPadOS, Android, Web, macOS, Windows, Linux
