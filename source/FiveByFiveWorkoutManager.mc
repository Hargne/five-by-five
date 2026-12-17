using Toybox.Application;
using Toybox.System;
using Toybox.Lang;
using Toybox.Math;
using Toybox.Time;

class FiveByFiveWorkoutManager {
  const PROFILE_KEY = "five_by_five_profile_v1";
  // Profile key used by earlier versions of the app; read so existing users keep their data.
  const LEGACY_PROFILE_KEY = "stronglifts_5x5_profile_v1";
  // Saved workouts, oldest first, capped at MAX_HISTORY_ENTRIES to stay within storage limits.
  const HISTORY_KEY = "five_by_five_history_v1";
  const MAX_HISTORY_ENTRIES = 50;

  const UNIT_KG = "kg";
  const UNIT_LB = "lb";
  const KG_TO_LB = 2.20462;
  // Plate increments in lb are double the kg ones (2.5 kg -> 5 lb, 5 kg -> 10 lb).
  const LB_INCREMENT_FACTOR = 2.0;
  // 5x5 deload rule: after this many failed workouts in a row at the same weight,
  // drop the weight by DELOAD_FACTOR (rounded to the nearest plate increment).
  const FAILURES_BEFORE_DELOAD = 3;
  const DELOAD_FACTOR = 0.9;
  // "Hard" progresses by this fraction of the exercise's increment (1.25 kg / 2.5 lb,
  // 2.5 kg / 5 lb for deadlift), to slow down before stalling.
  const HARD_INCREMENT_FACTOR = 0.5;
  // An empty Olympic bar; a deload never goes below it.
  const BAR_WEIGHT_KG = 20.0;
  const BAR_WEIGHT_LB = 45.0;

  var _unit = UNIT_KG;
  // Default weights and increments are in kg; they are converted when the unit is lb.
  var _workouts = [
      { :name => "A", :exercises => [
        { :name => "Squat", :sets => 5, :increment => 2.5, :weight => 20.0 },
        { :name => "Bench Press", :sets => 5, :increment => 2.5, :weight => 20.0 },
        { :name => "Barbell Row", :sets => 5, :increment => 2.5, :weight => 20.0 }
      ] },
      { :name => "B", :exercises => [
        { :name => "Squat", :sets => 5, :increment => 2.5, :weight => 20.0 },
        { :name => "Overhead Press", :sets => 5, :increment => 2.5, :weight => 20.0 },
        { :name => "Deadlift", :sets => 1, :increment => 5.0, :weight => 40.0 }
      ] }
  ];

  var _currentWorkout = null;
  // Failed workouts in a row at the current weight, by exercise name. Any weight
  // change (progression, deload or a manual edit) resets an exercise's count.
  var _failures = {};

  // While a workout is in progress: the weights and failure counts from when it
  // started. Changes made during the workout are kept in memory only (saveData
  // does nothing), so the workout can be saved or discarded as a whole at the end.
  var _workoutSnapshot = null;
  // Per-exercise results of the workout in progress, saved to history on save.
  var _workoutResults = [];

  function initialize() {
    loadSavedData();
  }

  function loadSavedData() {
    var data = Application.Storage.getValue(PROFILE_KEY);
    if (!(data instanceof Lang.Dictionary)) {
      data = Application.Storage.getValue(LEGACY_PROFILE_KEY);
    }

    // No saved data: start in the unit the watch itself is set to.
    if (!(data instanceof Lang.Dictionary)) {
      if (_deviceUsesPounds()) {
        _convertWorkouts(UNIT_LB);
        _unit = UNIT_LB;
      }
      return;
    }

    var savedData = data as Lang.Dictionary;

    // Weights are saved in the saved unit. Data from before units existed has no unit and is kg.
    var savedUnit = savedData["unit"];
    if (UNIT_LB.equals(savedUnit)) {
      _convertIncrements(UNIT_LB);
      _unit = UNIT_LB;
    }

    // Saved weights
    var savedWeights = savedData["weights"];
    if (savedWeights instanceof Lang.Dictionary) {
      savedWeights = savedWeights as Lang.Dictionary;

      _workouts = _workouts as Lang.Array;
      for (var i = 0; i < _workouts.size(); i += 1) {
        var workout = _workouts[i] as Lang.Dictionary;
        var exercises = workout[:exercises] as Lang.Array;
        for (var j = 0; j < exercises.size(); j += 1) {
          var exercise = exercises[j] as Lang.Dictionary;
          var exerciseName = exercise[:name] as Lang.String;
          if (savedWeights[exerciseName] != null) {
            exercise[:weight] = savedWeights[exerciseName].toFloat();
          }
        }
      }
    }

    var savedFailures = savedData["failures"];
    if (savedFailures instanceof Lang.Dictionary) {
      _failures = savedFailures;
    }

    var lastWorkoutName = savedData["lastWorkout"];
    if (lastWorkoutName != null) {
      // Select the opposite workout if the saved last workout is the same as the currently selected workout.
      selectWorkout(lastWorkoutName.equals("B") ? "B" : "A");
    }
  }

  // Persists the profile, unless a workout is in progress (see _workoutSnapshot).
  function saveData() {
    if (_workoutSnapshot != null) {
      return;
    }

    var weights = _currentWeights();
    var lastWorkout = (_currentWorkout != null) ? (_currentWorkout as Lang.Dictionary)[:name] : null;

    Application.Storage.setValue(PROFILE_KEY, {
      "unit" => _unit,
      "weights" => weights,
      "failures" => _failures,
      "lastWorkout" => lastWorkout
    });
  }

  // Weight of every exercise, by exercise name.
  function _currentWeights() {
    var weights = {};
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        weights[exercise[:name]] = exercise[:weight].toFloat();
      }
    }
    return weights;
  }

  function _copyDictionary(source) {
    var dictionary = source as Lang.Dictionary;
    var copy = {};
    var keys = dictionary.keys();
    for (var i = 0; i < keys.size(); i += 1) {
      copy[keys[i]] = dictionary[keys[i]];
    }
    return copy;
  }

  // Starts holding changes in memory until saveWorkout or discardWorkout.
  function beginWorkout() {
    _workoutSnapshot = {
      :weights => _currentWeights(),
      :failures => _copyDictionary(_failures)
    };
    _workoutResults = [];
  }

  // The results recorded so far in the workout in progress (see recordExerciseResult).
  function getWorkoutResults() {
    return _workoutResults;
  }

  function isWorkoutInProgress() {
    return _workoutSnapshot != null;
  }

  // Records how an exercise went, at its weight before any progression or deload.
  // result is "easy", "hard", "failed" or "skipped".
  function recordExerciseResult(exerciseName, result) {
    var exercise = _findExercise(exerciseName);
    if (exercise == null) {
      return;
    }
    _workoutResults.add({
      "name" => exerciseName,
      "weight" => exercise[:weight].toFloat(),
      "result" => result
    });
  }

  // Keeps the workout's changes, adds it to the history and selects the other
  // workout (A <-> B) for next time.
  function saveWorkout(durationMs) {
    if (_workoutSnapshot == null) {
      return;
    }
    var workoutName = (_currentWorkout as Lang.Dictionary)[:name] as Lang.String;
    _addToHistory({
      "date" => Time.now().value(),
      "workout" => workoutName,
      "durationMs" => durationMs,
      "unit" => _unit,
      "exercises" => _workoutResults
    });

    _workoutSnapshot = null;
    _workoutResults = [];
    selectWorkout(workoutName.equals("A") ? "B" : "A");
    saveData();
  }

  // Drops every change made during the workout (progressions, failures, deloads
  // and weight edits), restoring the state from when it started.
  function discardWorkout() {
    if (_workoutSnapshot == null) {
      return;
    }
    var snapshot = _workoutSnapshot as Lang.Dictionary;
    var weights = snapshot[:weights] as Lang.Dictionary;
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        exercise[:weight] = weights[exercise[:name]];
      }
    }
    _failures = snapshot[:failures];
    _workoutSnapshot = null;
    _workoutResults = [];
  }

  function getHistory() {
    var history = Application.Storage.getValue(HISTORY_KEY);
    return (history instanceof Lang.Array) ? history : [];
  }

  function _addToHistory(entry) {
    var history = getHistory() as Lang.Array;
    history.add(entry);
    if (history.size() > MAX_HISTORY_ENTRIES) {
      history = history.slice(history.size() - MAX_HISTORY_ENTRIES, null);
    }
    Application.Storage.setValue(HISTORY_KEY, history);
  }

  function getUnit() {
    return _unit;
  }

  // Switches unit and converts every weight, rounded to the nearest plate increment of the new unit.
  function setUnit(newUnit) {
    if (!UNIT_KG.equals(newUnit) && !UNIT_LB.equals(newUnit)) {
      return;
    }
    if (_unit.equals(newUnit)) {
      return;
    }
    _convertWorkouts(newUnit);
    _unit = newUnit;
    saveData();
  }

  function _deviceUsesPounds() {
    return System.getDeviceSettings().weightUnits == System.UNIT_STATUTE;
  }

  function _convertWorkouts(toUnit) {
    _convertIncrements(toUnit);

    var weightFactor = UNIT_LB.equals(toUnit) ? KG_TO_LB : 1.0 / KG_TO_LB;
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        var increment = exercise[:increment].toFloat();
        var converted = exercise[:weight].toFloat() * weightFactor;
        exercise[:weight] = Math.round(converted / increment) * increment;
      }
    }
  }

  function _convertIncrements(toUnit) {
    var factor = UNIT_LB.equals(toUnit) ? LB_INCREMENT_FACTOR : 1.0 / LB_INCREMENT_FACTOR;
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        exercise[:increment] = exercise[:increment].toFloat() * factor;
      }
    }
  }

  function getWorkoutByName(input) {
    var workoutName = input as Lang.String;
    if (!workoutName.equals("A") && !workoutName.equals("B")) {
        System.println("Invalid workout name: " + workoutName);
        return null;
    }
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var workout = allWorkouts[i] as Lang.Dictionary;
      if (workoutName.equals(workout[:name])) {
          return workout;
      }
    }
    return null;
  }

  function selectWorkout(workoutName) {
    var workout = getWorkoutByName(workoutName);
    if (workout != null) {
      _currentWorkout = workout;
    }
  }

  function getCurrentWorkout() {
    return _currentWorkout;
  }

  function getCurrentWorkoutExercises() {
    var currentWorkout = _currentWorkout as Lang.Dictionary;
    return currentWorkout[:exercises] as Lang.Array;
  }

  // Updates every workout containing the exercise (Squat is in both A and B), then saves.
  function editExerciseWeight(exerciseName, newWeight) {
    var found = false;
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        if (exercise[:name].equals(exerciseName)) {
          exercise[:weight] = newWeight;
          found = true;
        }
      }
    }

    if (!found) {
      System.println("Exercise not found: " + exerciseName);
      return;
    }
    _failures.remove(exerciseName);
    saveData();
  }

  // The first exercise with this name in any workout (shared exercises like
  // Squat have the same weight and increment in every workout), or null.
  function _findExercise(exerciseName) {
    var allWorkouts = _workouts as Lang.Array;
    for (var i = 0; i < allWorkouts.size(); i += 1) {
      var exercises = (allWorkouts[i] as Lang.Dictionary)[:exercises] as Lang.Array;
      for (var j = 0; j < exercises.size(); j += 1) {
        var exercise = exercises[j] as Lang.Dictionary;
        if (exercise[:name].equals(exerciseName)) {
          return exercise;
        }
      }
    }
    return null;
  }

  function getFailureCount(exerciseName) {
    var count = _failures[exerciseName];
    return (count == null) ? 0 : count;
  }

  // Whether failing the exercise once more would trigger a deload.
  function nextFailureDeloads(exerciseName) {
    return getFailureCount(exerciseName) + 1 >= FAILURES_BEFORE_DELOAD;
  }

  // All sets completed and it felt easy: add one plate increment for next time.
  function progressExercise(exerciseName) {
    var exercise = _findExercise(exerciseName);
    if (exercise == null) {
      return;
    }
    editExerciseWeight(exerciseName, exercise[:weight].toFloat() + exercise[:increment].toFloat());
  }

  // All sets completed but hard: add half an increment for next time, to slow
  // progression down before the lift stalls.
  function progressExerciseSlowly(exerciseName) {
    var exercise = _findExercise(exerciseName);
    if (exercise == null) {
      return;
    }
    editExerciseWeight(exerciseName, exercise[:weight].toFloat() + (exercise[:increment].toFloat() * HARD_INCREMENT_FACTOR));
  }

  // Couldn't complete the sets: keep the weight, and deload after
  // FAILURES_BEFORE_DELOAD failures in a row. Returns true if it deloaded.
  function failExercise(exerciseName) {
    var exercise = _findExercise(exerciseName);
    if (exercise == null) {
      return false;
    }

    var failures = getFailureCount(exerciseName) + 1;
    if (failures < FAILURES_BEFORE_DELOAD) {
      _failures[exerciseName] = failures;
      saveData();
      return false;
    }

    editExerciseWeight(exerciseName, getDeloadWeight(exerciseName));
    return true;
  }

  // The weight a deload would drop the exercise to: DELOAD_FACTOR of the current
  // weight, rounded to the nearest increment, and never below the empty bar (or
  // the current weight, if that is already lighter than the bar).
  function getDeloadWeight(exerciseName) {
    var exercise = _findExercise(exerciseName);
    var weight = exercise[:weight].toFloat();
    var increment = exercise[:increment].toFloat();
    var deloaded = Math.round((weight * DELOAD_FACTOR) / increment) * increment;
    var floor = getBarWeight();
    if (weight < floor) {
      floor = weight;
    }
    return (deloaded < floor) ? floor : deloaded;
  }

  function getBarWeight() {
    return UNIT_LB.equals(_unit) ? BAR_WEIGHT_LB : BAR_WEIGHT_KG;
  }

  // Up to two decimals (half increments give e.g. 61.25 kg), without trailing zeros.
  function formatWeight(value) {
    var text = value.toFloat().format("%.2f");
    if (text.find(".") != null) {
      while (text.substring(text.length() - 1, null).equals("0")) {
        text = text.substring(0, text.length() - 1);
      }
      if (text.substring(text.length() - 1, null).equals(".")) {
        text = text.substring(0, text.length() - 1);
      }
    }
    return text + " " + _unit;
  }

  function getWorkouts() {
    return _workouts as Lang.Array;
  }

  function getExerciseWeight(exercise) {
    exercise = exercise as Lang.Dictionary;
    return formatWeight(exercise[:weight]);
  }

  function exercisesToString(exercises) {
    var names = "";
    exercises = exercises as Lang.Array;
    for (var i = 0; i < exercises.size(); i += 1) {
      var exercise = exercises[i] as Lang.Dictionary;
      if (i > 0) {
          names += ", ";
      }
      names += exercise[:name];
    }
    return names;
  }
}
