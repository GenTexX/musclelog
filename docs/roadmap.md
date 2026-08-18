# Roadmap

Eight milestones. Every one of them ends with an app you can take to the gym — the
scope grows, but it is never in a broken half-state. Feature numbers in brackets refer
to the original 20-feature list.

## M0 — Foundation ✅
Flutter project scaffold, drift schema with indexes and foreign-key enforcement,
versioned seed import, settings store, unit conversion and formatting helpers,
1RM and progression rules, dark-first theming, and the navigation shell. 76 tests
covering conversion round-trips, both 1RM formulas, the progression rule's edge
cases, the seed importer's preserve-user-edits contract, schema integrity, and a
settings screen that exercises the stack end to end.

*The only milestone that ends without a usable app — the tabs are placeholders
that name the milestone which fills them.*

## M1 — Log a workout `[1] [2] [4-partial] [5] [6] [14]`
Exercise library screen with search and muscle/equipment filters. Create a custom
exercise. Start an empty workout, add exercises, log weight × reps, complete sets,
finish the workout. History list of finished workouts, tap to view detail.

**This is the first usable version.** Everything after it is leverage.

## M2 — Make logging fast `[7] [8] [9] [12] [13]`
The inline `Last time: 80 × 10` under every set row — pulled from the most recent
session containing that exercise, and the single most important detail in the app.
One-tap quick-copy of the previous session's sets. Set types (normal / warm-up /
drop / failure) with distinct visual treatment. Persistent exercise notes and
per-session workout notes.

## M3 — Routines `[3] [4] [5]`
Create and edit reusable routines (Push / Pull / Legs). Start a workout from a
template in one tap. Reorder, add and remove exercises freely mid-workout, without
mutating the template.

## M4 — Timers `[10] [11]`
Rest timer auto-starting on set completion, with a global default, per-exercise
override, and +15s / −15s / skip controls. Local notification with sound and vibration
so it survives backgrounding. Workout elapsed timer in the app bar, correct across
app restarts.

## M5 — Progress `[15] [16] [17] [18]`
Per-exercise history view. Charts for top weight, total volume, rep count, and
estimated 1RM over time. Automatic PR detection with an in-workout celebration when
one lands. Progressive-overload suggestion shown as ghost text on the next session's
first working set.

## M6 — Body tracking `[19]`
Body weight and tape measurements with dated entries, per-metric charts sharing the
chart components from M5, and a quick-entry sheet.

## M7 — Backup `[20]`
Full JSON export and import through the share sheet and file picker, with validation,
a preview of what will be restored, and a replace-or-merge choice. CSV export for
workouts, sets, and measurements. Round-trip tests: export → wipe → import → assert
the database is byte-identical.

## M8 — Polish
kg/lb toggle verified across every screen, empty states, haptics, accessibility pass,
app icon, first-run experience, performance check against a synthetic two-year
database.

---

## Deliberately not in v1
Cloud sync, sharing, social features, plate calculator, supersets, cardio/duration
tracking, RIR/RPE as a primary flow, Apple Health / Google Fit integration, watch app.

Supersets and cardio are the two most likely to be missed. The schema leaves room for
both (`sets` can grow duration/distance columns; a `supersetGroup` on
`workoutExercises` covers grouping) without a rewrite.
