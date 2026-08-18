# MuscleLog

A gym workout logger for iOS and Android. Local only — no account, no server, no
subscription, no telemetry. Your data lives on your phone, and you move it between
devices by exporting a file and importing it on the other side.

## Status

**M0 (foundation) complete.** The database, seed import, unit handling, 1RM and
progression rules, theming and navigation shell are in place and tested; the
feature tabs are placeholders naming the milestone that fills them.

- [`docs/decisions.md`](docs/decisions.md) — what we chose and why
- [`docs/data-model.md`](docs/data-model.md) — schema, derived values, export format
- [`docs/roadmap.md`](docs/roadmap.md) — milestones

## Setup

Generated code (drift's `*.g.dart`) is not committed, so a fresh clone needs one
extra step:

```sh
flutter pub get
dart run build_runner build     # re-run after any change to a table definition
flutter test
flutter run
```

## Stack

Flutter · drift/SQLite · Riverpod · go_router · fl_chart · flutter_local_notifications

## Principles

1. **The active-workout screen is the product.** Every other screen can be plain;
   that one has to be fast and thumb-friendly, with `Last time: 80 × 10` always
   visible under the set you are about to do.
2. **Nothing leaves the device.** No network code in the app at all.
3. **Your data is portable.** Export is a first-class, tested feature from day one,
   not an afterthought bolted on before launch.
4. **kg is canonical.** Stored in kilograms and centimetres; the display unit is a
   preference that can be flipped at any time.

## Licence

GPLv3. Revisit before any app-store submission — see D5 in `docs/decisions.md`.
