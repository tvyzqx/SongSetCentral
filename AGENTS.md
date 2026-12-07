# AGENTS.md — SongSetCentral

Flutter 3.41.9 (`.fvmrc`), Dart 3.11, Riverpod, go_router, drift, gen-l10n (de/en).

- Aufbau, Architektur, Fahrplan: `docs/PROJECT_PLAN.md`. Aktueller Stand: `docs/PROJEKTSTAND.md` (bei jedem Feature mitpflegen).
- Prüflauf: `flutter pub get && dart run build_runner build --delete-conflicting-outputs && flutter gen-l10n && flutter analyze && flutter test`
- Neue Texte immer in `lib/l10n/arb/app_de.arb` und `app_en.arb`; Bedienelemente mit Semantics/Tooltip.
- Keine neuen Pakete ohne Freigabe. Kein Merge nach `main` durch Agenten.
