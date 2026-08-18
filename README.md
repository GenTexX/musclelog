# MuscleLog

A gym workout logger for iOS and Android. Local only — no account, no server, no
subscription, no telemetry. Your data lives on your phone, and you move it between
devices by exporting a file and importing it on the other side.

## Status

Planning complete, implementation starting. See:

- [`docs/decisions.md`](docs/decisions.md) — what we chose and why
- [`docs/data-model.md`](docs/data-model.md) — schema, derived values, export format
- [`docs/roadmap.md`](docs/roadmap.md) — milestones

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
