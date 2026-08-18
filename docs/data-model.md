# Data Model

SQLite via drift. All weights in **kilograms**, all lengths in **centimetres**, all
timestamps stored as UTC epoch milliseconds. Every table carries a UUIDv4 text `id`
plus `createdAt` / `updatedAt`, so exports from two devices can in principle be merged
without key collisions.

## Catalogue

### `exercises`
| column | type | notes |
|---|---|---|
| `id` | TEXT PK | uuid |
| `name` | TEXT | e.g. "Cable Row – Wide Grip" |
| `primaryMuscle` | TEXT | enum-backed: chest, lats, upperBack, lowerBack, traps, shoulders, biceps, triceps, forearms, quads, hamstrings, glutes, calves, abs, neck, fullBody |
| `secondaryMuscles` | TEXT | JSON array of the same enum |
| `equipment` | TEXT | barbell, dumbbell, machine, cable, bodyweight, kettlebell, band, other |
| `instructions` | TEXT? | free text |
| `imagePath` | TEXT? | relative path in app documents dir; user photo or bundled asset |
| `notes` | TEXT? | **persistent** exercise note — "Seat position 4". Shown every time. |
| `defaultRestSeconds` | INT? | overrides the global rest default |
| `incrementKg` | REAL? | overrides the global progression increment |
| `seedKey` | TEXT? UNIQUE | stable key for seeded exercises; null for custom |
| `isCustom` | BOOL | |
| `isUserModified` | BOOL | set when a user edits a seeded exercise; pins it against seed refreshes |
| `isArchived` | BOOL | hidden from pickers, history preserved |

Indexes: `name`, `primaryMuscle`, `isArchived`.

### `routines` / `routineExercises`
`routines`: `id`, `name` ("Push", "Pull", "Legs"), `notes`, `sortOrder`, `isArchived`.

`routineExercises`: `id`, `routineId`, `exerciseId`, `sortOrder`, `targetSets` INT?,
`targetRepsMin` INT?, `targetRepsMax` INT?, `notes` TEXT?.

Templates are copied into a workout at start time, never referenced live — editing a
routine must not rewrite past workouts.

## Logging

### `workouts`
`id`, `routineId` TEXT? (provenance only), `name`, `startedAt`, `endedAt` INT?,
`accumulatedSeconds` INT (elapsed excluding paused time), `notes` TEXT?
("Poor sleep today"), `isFinished` BOOL.

An unfinished workout is the in-progress session — there is at most one, and it is
recovered on app restart.

### `workoutExercises`
`id`, `workoutId`, `exerciseId`, `sortOrder`, `notes` TEXT? (note **for this session
only**, distinct from the persistent note on `exercises`).

Rows can be added or removed mid-workout; nothing locks the session to its template.

### `sets`
| column | type | notes |
|---|---|---|
| `id` | TEXT PK | |
| `workoutExerciseId` | TEXT FK | |
| `setIndex` | INT | order within the exercise |
| `weightKg` | REAL? | null for bodyweight |
| `reps` | INT? | |
| `setType` | TEXT | `normal`, `warmup`, `drop`, `failure` |
| `rpe` | REAL? | optional, hidden by default |
| `isCompleted` | BOOL | the checkmark that starts the rest timer |
| `completedAt` | INT? | |

Indexes: `workoutExerciseId`, and a composite covering the "last time" lookup.

**Warm-up sets are excluded** from volume, PRs, and progression suggestions. Drop and
failure sets count toward volume and PRs but not toward the progression rule.

## Derived

### `personalRecords`
Recomputed whenever a set is completed or edited, not trusted as the only copy of the
truth — a full rebuild from `sets` must always produce the same table.

`id`, `exerciseId`, `recordType`, `value` REAL, `secondaryValue` REAL?, `setId` TEXT?,
`workoutId` TEXT, `achievedAt` INT.

`recordType` ∈ `maxWeight`, `maxEstimated1RM`, `maxRepsAtWeight` (`secondaryValue` =
the weight), `maxSetVolume`, `maxSessionVolume`.

### Estimated 1RM
Epley by default: `weight × (1 + reps / 30)`, returning `weight` exactly when
`reps == 1`. Brzycki (`weight × 36 / (37 - reps)`) available as a setting. The
two agree exactly at 10 reps; below that Brzycki reads lower and above it
higher, so switching the setting can reorder a user's 1RM records. Neither is
evaluated past 30 reps — Brzycki's denominator reaches zero at 37, and both are
guesswork long before that. The formula used is a display concern —
only raw weight and reps are stored, so switching formulas retroactively recomputes
every chart and PR.

### Progression suggestion
Pure function, no AI, no stored state:

> If every `normal` set of the last session for this exercise met or exceeded its
> target reps at the same weight, suggest `lastWeight + increment`, where increment is
> the per-exercise override, else the per-equipment default (barbell and cable 2.5 kg,
> dumbbell 2 kg, kettlebell 4 kg, machine 5 kg, bodyweight and bands 0).
> Otherwise repeat last weight.

Three cases fall outside that: a session whose working sets used *different*
loads (a ramp) suggests the heaviest of them and holds; equipment with no
meaningful increment holds the load and progresses by reps; and a session with
no usable working sets produces no suggestion at all rather than a guess.

`targetReps` is resolved by the caller through the chain: the routine's target
rep maximum, else the exercise default, else the global `defaultTargetReps`
setting. Suggestions are rounded to a plate-friendly step for the display unit
at render time, not in the rule.

## Body tracking

### `bodyMeasurements`
`id`, `measuredAt`, `metric` TEXT, `value` REAL, `notes` TEXT?.

`metric` ∈ `bodyWeight` (kg), `bodyFatPercent`, `chest`, `waist`, `hips`, `neck`,
`shoulders`, `leftArm`, `rightArm`, `leftThigh`, `rightThigh`, `leftCalf`,
`rightCalf` (all cm). One row per metric per reading, so a user can log body weight
daily and a tape measure monthly without empty columns.

## Settings

Key-value table read through a typed `AppSettingsSnapshot`: `weightUnit`
(kg|lb), `lengthUnit` (cm|in), `defaultRestSeconds`, `restTimerAutoStart`,
`restTimerSound`, `e1rmFormula`, `themeMode`, `firstDayOfWeek`,
`defaultTargetReps`, `seedVersion`.

Only values that differ from their default are stored, so a fresh install has
an empty settings table and later changes to a default still reach existing
users. Any value the build cannot parse falls back to the default rather than
throwing — a backup written by a newer version must not break the settings
screen of an older one.

## Export format

```jsonc
{
  "format": "musclelog-backup",
  "schemaVersion": 1,
  "appVersion": "1.0.0",
  "exportedAt": "2026-08-18T09:32:00Z",
  "units": { "weight": "kg", "length": "cm" },  // always canonical
  "data": {
    "exercises": [...], "routines": [...], "routineExercises": [...],
    "workouts": [...], "workoutExercises": [...], "sets": [...],
    "bodyMeasurements": [...], "settings": {...}
  }
}
```

`personalRecords` is deliberately **not** exported — it is derived, and rebuilding it
on import guarantees the imported database is self-consistent.

Import checks `format` and `schemaVersion` first, runs older versions through the same
migration chain the database uses, and writes everything in one transaction.
