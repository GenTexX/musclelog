# Architecture Decisions

Locked-in decisions for MuscleLog v1. Each entry records the choice, why, and what
it rules out. Revisit by adding a new entry rather than editing history.

## D1 — Flutter

One Dart codebase for iOS and Android. Chosen over React Native and native for
scroll/animation performance on the active-workout screen, which is the screen the
user taps hundreds of times per session, and for a mature local-database story.

Accepted cost: a smaller package ecosystem than RN, and iOS builds require a Mac.

## D2 — SQLite via drift

Relational schema with a typed, compile-time-checked query layer (drift). Indexed
queries keep "every previous Bench Press session", volume-over-time charts, and PR
detection fast after years of logging. Migrations are explicit and versioned.

Rejected: JSON blob storage (every chart becomes a full scan) and Realm/Isar
(heavier native dependency, weaker aggregation story).

## D3 — kg is canonical, display unit is a preference

Every weight is stored in the database as kilograms (`REAL`). Lengths are stored in
centimetres. Conversion to lb/in happens at the UI edge only.

Consequences: the display-unit setting can be flipped at any time with zero data
migration; charts, PRs and volume totals never mix units; export files are always
unambiguous. Rounding for display uses 1 decimal place for kg, whole/half for lb.

## D4 — Local only, no account, no network

The app makes no network calls at all. There is no login, no telemetry, no crash
reporting. Device migration is: export a file on the old device, import it on the new
one.

Consequence: the export/import path is not a nice-to-have, it is the only way a user
keeps their data. It ships as a first-class, tested feature (see D8).

## D5 — Personal builds for now

No App Store or Play Store submission yet. Android via sideloaded APK, iOS via a
local dev build / TestFlight. GPLv3 stays as-is; the App Store licence conflict is
only a problem at submission time, so we revisit licensing if and when we publish.

Consequence: no store accounts needed ($0), no review latency, and we can change the
data model freely before anyone else depends on it.

## D6 — Seed exercises are data, not code

The exercise library ships as a versioned JSON asset (`assets/seed/exercises.json`).
On first run it is imported into the database; on app upgrade, new entries are added
and unmodified seed entries are refreshed, while user edits and custom exercises are
never touched (matched on a stable `seedKey`).

Rationale: this app is being built for its author first. Exercises get added
conversationally — "here's the machine at my gym, here's a photo" — and each addition
should be a small append to a JSON file, not a code change or a migration. The v1 seed
is a modest set of common barbell/dumbbell/bodyweight/cable lifts; the library grows
from there.

Custom exercises created in-app are therefore not a second-class citizen — they use
the same table and the same fields, with `isCustom = true` and no `seedKey`.

## D7 — Rest timer uses local notifications

The rest timer keeps running when the app is backgrounded or the screen is off, and
fires a local notification with sound and vibration when rest is up. Implemented with
`flutter_local_notifications` plus a scheduled notification, so accuracy does not
depend on the app staying alive.

Cost: one notification-permission prompt on first use. Still no network, no account.
The timer's remaining duration is also persisted, so force-quitting and reopening the
app restores the correct countdown.

## D8 — Manual export and import

- **JSON** — full, round-trippable backup of every table plus a `schemaVersion`.
  This is the device-migration format.
- **CSV** — a flat, spreadsheet-friendly export of workouts, sets, and measurements.
  Export only; not an import format.

Delivered through the system share sheet, read back through the system file picker.
Import validates the file, shows a preview of what it will restore, and offers
**replace** or **merge** before writing anything.

Rejected for v1: scheduled auto-backup (background-task plumbing, and iOS folder
access differs enough from Android that the two platforms would not behave alike).

## D9 — Vertical slices

Every milestone ends with an app that can be taken to the gym. The first milestone is
a usable logger; templates, timers, charts, PRs, measurements and export layer on top.
Rejected: building the full data layer before any UI, which delays real feedback and
tends to bake in schema mistakes that only UI work surfaces.

## D10 — Riverpod for state, go_router for navigation

The database is the single source of truth. Drift's reactive streams feed Riverpod
providers, so a logged set updates history, charts, and PR state without manual cache
invalidation. Riverpod chosen over Bloc for less ceremony per feature at this scale.
