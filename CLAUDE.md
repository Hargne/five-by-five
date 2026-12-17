# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Garmin Connect IQ watch app (Monkey C) for tracking 5x5 strength training workouts (StrongLifts-style: workout A/B, 3 exercises each, weight progression). Targets `fr245`, `fenix847mm`, and `fr965` (see `manifest.xml`).

## Commands

Build (always pass `-d`, otherwise device-specific resource folders like `resources-fenix8/` are skipped):

```bash
monkeyc -f monkey.jungle -d <device-id> -o bin/FiveByFive.prg -y /path/to/developer_key.der
```

Run in simulator (simulator must already be running in another terminal via `simulator`):

```bash
monkeydo bin/FiveByFive.prg <device-id>
```

Dev loop (watches `source/`, `resources*`, `manifest.xml`, `monkey.jungle`; rebuilds and redeploys on change):

```bash
scripts/dev-sim.sh -d fr245
# or: CONNECTIQ_DEVICE_ID=fr245 CONNECTIQ_KEY_PATH=... CONNECTIQ_SDK_HOME=... scripts/dev-sim.sh
```

Build a signed submission package (`.iq`):

```bash
scripts/build-iq-package.sh -s "/path/to/connectiq-sdk"
```

There is no test suite, linter, or single-test runner in this repo — verification is done by building and running in the simulator (or on a physical device).

## Architecture

### View navigation

`FiveByFiveMainViewManager` (`source/FiveByFiveViewManager.mc`) is the single navigation hub. Views are named by symbols in the `FiveByFiveView` module (`SELECT_WORKOUT`, `WORKOUT_MENU`, `WORKOUT_EXERCISES_LIST`, `EDIT_EXERCISE`, `WARMUP_SELECTION`, `WARMUP`, `REST`, `EXERCISE`, `EXERCISE_SETTINGS`, `EXERCISE_WEIGHT_EDIT`, `EFFORT`, `WORKOUT_PAUSE_MENU`, `WORKOUT_COMPLETE`, `WORKOUT_SAVE_MENU`). Views are lazily created and cached (one instance per view type, reused across visits); `_getViewByName` both constructs the view the first time and refreshes it with current data (`setWorkout(...)`, `setExercises(...)`) on every visit. `transitionTo(viewName, transition)` wraps `WatchUi.switchToView`, always pairing the target view with a fresh `FiveByFiveInputDelegate`. Each screen's "what happens next" logic (where a menu choice or back-press leads) lives in the manager's callback methods (`onWorkoutMenuSelection`, `onWorkoutExercisesListBack`, etc.), not in the view itself — views only report *that* something happened via injected callbacks, not *what should happen next*.

`FiveByFiveApp` (`source/FiveByFiveApp.mc`, the `AppBase` entry point) only owns the `FiveByFiveMainViewManager` and delegates `getInitialView()` to it.

### Input handling

All views share one delegate class, `FiveByFiveInputDelegate` (`source/FiveByFiveInputDelegate.mc`), constructed fresh per view transition and wired to that view. It translates raw key events into semantic calls the current view must implement: `handleLapPress`, `handleUpPress`/`handleUpHold` (hold detection via timing in `onKeyPressed`/`onKeyReleased`), `handleDownPress`, `handleBackPress`. Key handling intentionally spans multiple callbacks (`onKeyPressed`, `onKeyReleased`, `onKey`, `onBack`, `onPreviousPage`) because different devices surface the same physical button through different events (e.g. FR245 START/STOP vs. ESC/BACK vs. a `onPreviousPage` echo of UP) — the dedupe logic (`_backHandledAt`, `_upHandledAt`) exists to stop the same physical press being handled twice. During an activity recording the Back/Lap button reports as `KEY_LAP`, so `KEY_LAP` is treated as Back; Start/Stop is `KEY_ENTER`/`KEY_START` (`handleLapPress` is a legacy name for "advance"). Views are duck-typed (`_view has :handleUpHold`), not interface-typed, so a view only needs to implement the handlers relevant to it.

### View templates vs. concrete views

Reusable base views in `source/views/templates/` do all the rendering; concrete views subclass them and only supply data/behavior:

- **`SelectionViewTemplate`** — a scrollable list of `[title, description?]` options with one item visually enlarged/focused. Concrete subclasses: `SelectWorkoutView`, `WorkoutMenuView`, `WorkoutExercisesListView`, `WarmupSelectionView`, `ExerciseSettingsView`, `EffortView`. Subclasses pass static or computed options to `initialize`, call `assignOnSelectHandler`/`assignOnBackHandler`, and translate the selected index/title into a domain action.
- **`ListMenuViewTemplate`** — a white, title-less menu of plain string options: the selected one large and black in the center, neighbours smaller and gray above/below. With `setBackgroundView` it becomes a drawer that slides in from the right over that view (drawn by calling its `onUpdate`, since Connect IQ cannot layer views), leaving a strip of it visible on the left. Concrete subclasses: `WorkoutPauseMenuView` (Back during a workout) and `WorkoutSaveMenuView` (Save/Discard after the workout complete screen).
- **`InputViewTemplate`** — a single numeric (or time) value editor with per-digit editing, step preview, and hold-to-fast-forward. `EditExerciseView` is the only current subclass (editing an exercise's weight, from the exercise list or from the in-workout settings).

When changing rendering/layout behavior shared across screens (fonts, spacing, selection highlight, digit stepping), edit the template, not the concrete view.

One per-device sizing quirk: Garmin's built-in number fonts report a `getFontHeight()` that includes headroom above the visible glyph, causing the drawn digits to look vertically off-center. `InputViewTemplate` corrects for this with `_numberFontTopPaddingRatio`, loaded from the `NumberFontTopPadding` resource (`resources/fontMetrics/fontMetrics.xml`, overridden per-device in `resources-fenix8/fontMetrics/fontMetrics.xml`). When adding support for a new device, check whether it needs its own override (tune by eye in the simulator).

### Workout data and persistence

`FiveByFiveWorkoutManager` (`source/FiveByFiveWorkoutManager.mc`) owns the in-memory workout list (`A`/`B`, each a dict of `:name`/`:exercises`, where each exercise is `:name`/`:sets`/`:increment`/`:weight`) and is the single source of truth passed into views. It is also responsible for:
- **Persistence**: `Application.Storage` under `PROFILE_KEY` (`"five_by_five_profile_v1"`), falling back to `LEGACY_PROFILE_KEY` (`"stronglifts_5x5_profile_v1"`) for pre-rename installs. Saved shape: `{"unit", "weights" (by exercise name), "failures" (by exercise name), "lastWorkout"}` (`"lastWorkout"` is really the selected workout, the one shown on next launch). Saved workouts go to a separate `HISTORY_KEY` (`"five_by_five_history_v1"`) list, capped at 50 entries.
- **Workout transactions**: `beginWorkout()` snapshots weights and failure counts, and until `saveWorkout()` or `discardWorkout()` `saveData()` is a no-op, so everything changed during a workout (progression, failures, deloads, mid-workout weight edits) is kept or dropped together. Cancel Workout and Discard both call `discardWorkout()`.
- **Units**: kg or lb, auto-detected from device settings on first run (`_deviceUsesPounds`), switchable later via `setUnit`. Switching converts every stored weight *and* every exercise's plate increment (lb increments are `LB_INCREMENT_FACTOR` = 2x the kg ones), rounding to the nearest increment in the new unit.
- **Cross-workout edits**: editing an exercise's weight (`editExerciseWeight`) updates every workout containing that exercise by name (e.g. "Squat" appears in both A and B), not just the currently selected one.

`source/FiveByFiveWorkoutLogic.mc` (module `FiveByFiveWorkoutLogic`) defines a separate, static `WORKOUT_A`/`WORKOUT_B` and formatting helper — it is currently dead code, not referenced anywhere in `source/`. Don't assume it's the live workout definition; `FiveByFiveWorkoutManager._workouts` is.

### Activity recording

`FiveByFiveActivityRecorder` (`source/FiveByFiveActivityRecorder.mc`) records the workout as a Strength Training activity that syncs to Garmin Connect. The view manager starts it when the warmup timer starts (or at `startWorkout` without a warmup), adds a lap at every warmup/rest/set boundary, stops the timer on the complete screen, and saves or discards it together with the workout (Save/Discard, Cancel Workout, leaving the warmup, or the app stopping). Connect IQ can't write Garmin's native strength set data, so Connect shows laps, not its exercise/set table. The weight lifted per exercise is added as custom session fields (`FitContributor`): labels and units are fixed per field in `resources/fitContributions/fitContributions.xml` (one field per exercise per unit, ids 0-4 kg and 10-14 lb), which must stay in sync with `FIELD_IDS` in the recorder. A new exercise needs a field in both units plus its label string.

### Resources and multi-device support

`monkey.jungle` defines `base.resourcePath = resources` plus a device-specific addition: `fenix847mm.resourcePath` appends `resources-fenix8`. This is the pattern to follow for any future per-device resource override (strings, drawables, or `jsonData` tuning values) — add a `resources-<device>/` folder with just the overridden files and wire it into `monkey.jungle`.
