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
- **Sync:** the group's own server, [songsetcentral-server](https://github.com/tvyzqx/songsetcentral-server)
  (PocketBase, several at a time), and WebDAV backup (single-user/own cloud)
- **Design system:** "Spotlight" — dark-first, glassmorphism, gradient accents
  (bundled fonts, `lucide_icons`, `flutter_animate`, `fl_chart`)
- **AI:** Anthropic Claude (server-proxied)

## Architecture

Feature-first. `lib/core` holds cross-cutting concerns (theme, tokens, routing,
models, widgets, sync, files, music, locale), `lib/db` the offline-first database, and
`lib/features/<name>` one folder per domain.

## Getting started

```bash
flutter pub get
dart run build_runner build      # generate drift code
flutter gen-l10n                 # generate localizations
flutter run
```

Sharing with a group needs a server; the app works entirely without one. To set
one up, see the [guide](https://github.com/tvyzqx/songsetcentral-server/blob/main/docs/anleitung/installation.en.md).
The tests in `test/sync` start real servers from a checkout of that repository
(`SSC_SERVER_DIR`, default `/opt/songsetcentral-server`) and are skipped without it.

Web build: `tool/web_database.sh` builds the database worker, `tool/web_fonts.py` fetches the
fallback fonts (both only after an update of Flutter or drift), then
`flutter build web --release --no-web-resources-cdn --no-wasm-dry-run`.

- **Bundle ID:** `app.tvelope.songsetcentral`
- **Platforms:** iOS, iPadOS, Android, Web, macOS, Windows, Linux

## License

MIT with the [Commons Clause](LICENSE): everybody may use, install and change SongSetCentral, also in a
company, and pass it on free of charge. Selling it, or a paid service that essentially consists of it, is not allowed.
Third-party parts keep their own licenses (in the app under Settings → Open-source licences).
