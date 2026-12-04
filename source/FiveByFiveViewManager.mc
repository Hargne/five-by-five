using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

module FiveByFiveView {
  const SELECT_WORKOUT = :SELECT_WORKOUT;
  const WORKOUT_MENU = :WORKOUT_MENU;
  const WORKOUT_EXERCISES_LIST = :WORKOUT_EXERCISES_LIST;
  const EDIT_EXERCISE = :EDIT_EXERCISE;
  const WARMUP_SELECTION = :WARMUP_SELECTION;
  const WARMUP = :WARMUP;
  const REST = :REST;
  const EXERCISE = :EXERCISE;
  const EXERCISE_SETTINGS = :EXERCISE_SETTINGS;
  const EXERCISE_WEIGHT_EDIT = :EXERCISE_WEIGHT_EDIT;
  const EFFORT = :EFFORT;
  const WORKOUT_PAUSE_MENU = :WORKOUT_PAUSE_MENU;
}

class FiveByFiveMainViewManager {
  var _workoutManager;
  var _currentView;
  var _selectWorkoutView;
  var _workoutMenuView;
  var _workoutExercisesListView;
  var _warmupSelectionView;
  var _warmupView;
  var _restView;
  var _exerciseView;
  var _exerciseSettingsView;
  var _effortView;
  var _pauseMenuView;
  // The workout view the pause menu was opened from, returned to on Resume.
  var _pausedFromView;
  // The workout view the exercise settings were opened from, returned to when they close.
  var _settingsFromView;

  // Position in the active workout: index into the current workout's exercises
  // and the 1-based set number of that exercise (the upcoming set while resting,
  // the current one during the set).
  var _exerciseIndex;
  var _setNumber;

  function initialize() {
    _workoutManager = new FiveByFiveWorkoutManager();
    _selectWorkoutView = null;
    _workoutMenuView = null;
    _workoutExercisesListView = null;
    _warmupSelectionView = null;
    _warmupView = null;
    _restView = null;
    _exerciseView = null;
    _exerciseSettingsView = null;
    _effortView = null;
    _pauseMenuView = null;
    _pausedFromView = null;
    _settingsFromView = null;
    _exerciseIndex = 0;
    _setNumber = 1;
  }

  function getInitialView() {
    var viewName = _workoutManager.getCurrentWorkout() == null ? FiveByFiveView.SELECT_WORKOUT : FiveByFiveView.WORKOUT_MENU;
    _currentView = viewName;

    var view = _getViewByName(viewName);
    return [view, new FiveByFiveInputDelegate(view)];
  }

  function transitionTo(viewName, transition) {
    var targetView = _getViewByName(viewName);
    WatchUi.switchToView(targetView, new FiveByFiveInputDelegate(targetView), transition);
    _currentView = viewName;
  }

  function _getViewByName(viewName) {
    if (viewName == FiveByFiveView.SELECT_WORKOUT) {
      if (_selectWorkoutView == null) {
        _selectWorkoutView = new SelectWorkoutView(_workoutManager, method(:onWorkoutSelected));
      }
      return _selectWorkoutView;
    }

    if (viewName == FiveByFiveView.WORKOUT_MENU) {
      if (_workoutMenuView == null) {
        _workoutMenuView = new WorkoutMenuView(method(:onWorkoutMenuSelection));
        _workoutMenuView.assignOnBackHandler(method(:onWorkoutMenuBack));
      }
      _workoutMenuView.setWorkout(_workoutManager.getCurrentWorkout());
      return _workoutMenuView;
    }

    if (viewName == FiveByFiveView.WORKOUT_EXERCISES_LIST) {
      if (_workoutExercisesListView == null) {
        _workoutExercisesListView = new WorkoutExercisesListView(_workoutManager, method(:onEnterExerciseEdit));
        _workoutExercisesListView.assignOnBackHandler(method(:onWorkoutExercisesListBack));
      }
      _workoutExercisesListView.setExercises(_workoutManager.getCurrentWorkoutExercises());
      return _workoutExercisesListView;
    }

    if (viewName == FiveByFiveView.WARMUP_SELECTION) {
      if (_warmupSelectionView == null) {
        _warmupSelectionView = new WarmupSelectionView(_workoutManager, method(:onWarmupSelected));
        _warmupSelectionView.assignOnBackHandler(method(:onWarmupSelectionBack));
      }
      return _warmupSelectionView;
    }

    if (viewName == FiveByFiveView.WARMUP) {
      if (_warmupView == null) {
        _warmupView = new WarmupView(method(:onWarmupEnded));
        _warmupView.assignOnBackHandler(method(:onWarmupBack));
      }
      _warmupView.reset();
      return _warmupView;
    }

    if (viewName == FiveByFiveView.REST) {
      if (_restView == null) {
        _restView = new RestView(_workoutManager);
        _restView.assignOnBackHandler(method(:onWorkoutBack));
        _restView.assignOnRestEndedHandler(method(:onRestEnded));
        _restView.assignOnOpenSettingsHandler(method(:onOpenExerciseSettings));
      }
      var exercises = _workoutManager.getCurrentWorkoutExercises();
      _restView.startRest(exercises[_exerciseIndex], _setNumber);
      return _restView;
    }

    if (viewName == FiveByFiveView.EXERCISE) {
      if (_exerciseView == null) {
        _exerciseView = new ExerciseView(_workoutManager);
        _exerciseView.assignOnBackHandler(method(:onWorkoutBack));
        _exerciseView.assignOnSetDoneHandler(method(:onSetDone));
        _exerciseView.assignOnOpenSettingsHandler(method(:onOpenExerciseSettings));
      }
      var exercises = _workoutManager.getCurrentWorkoutExercises();
      _exerciseView.startSet(exercises[_exerciseIndex], _setNumber);
      return _exerciseView;
    }

    if (viewName == FiveByFiveView.EXERCISE_SETTINGS) {
      if (_exerciseSettingsView == null) {
        _exerciseSettingsView = new ExerciseSettingsView(_workoutManager, method(:onExerciseSettingsSelection));
        _exerciseSettingsView.assignOnBackHandler(method(:onExerciseSettingsBack));
      }
      _exerciseSettingsView.setExercise(_currentExercise());
      return _exerciseSettingsView;
    }

    if (viewName == FiveByFiveView.EFFORT) {
      if (_effortView == null) {
        // No Back handler: the question can only be left by answering it.
        _effortView = new EffortView(_workoutManager, method(:onEffortSelected));
      }
      _effortView.setExercise(_currentExercise());
      return _effortView;
    }

    if (viewName == FiveByFiveView.WORKOUT_PAUSE_MENU) {
      if (_pauseMenuView == null) {
        _pauseMenuView = new WorkoutPauseMenuView(method(:onPauseMenuSelection));
        _pauseMenuView.assignOnBackHandler(method(:resumeWorkout));
      }
      _pauseMenuView.setSelectedIndex(0);
      _pauseMenuView.setBackgroundView(_pausedView());
      return _pauseMenuView;
    }

    return null;
  }

  function onWorkoutSelected() {
    transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_LEFT);
  }
  
  function onWorkoutMenuBack() {
    transitionTo(FiveByFiveView.SELECT_WORKOUT, WatchUi.SLIDE_RIGHT);
  }

  function onWorkoutMenuSelection(selectedOption) {
    var option = selectedOption;

    if (option == WorkoutMenuOptions.START_WORKOUT) {
      transitionTo(FiveByFiveView.WARMUP_SELECTION, WatchUi.SLIDE_LEFT);
    } else if (option == WorkoutMenuOptions.VIEW_EXERCISES) {
      transitionTo(FiveByFiveView.WORKOUT_EXERCISES_LIST, WatchUi.SLIDE_LEFT);
    } else if (option == WorkoutMenuOptions.SWITCH_WORKOUT) {
      transitionTo(FiveByFiveView.SELECT_WORKOUT, WatchUi.SLIDE_RIGHT);
    }
  }

  function onWarmupSelectionBack() {
    transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_RIGHT);
  }

  function onWarmupSelected(selectedIndex) {
    if (selectedIndex == 0) {
      transitionTo(FiveByFiveView.WARMUP, WatchUi.SLIDE_LEFT);
    } else {
      startWorkout();
    }
  }

  function onWarmupBack() {
    transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_RIGHT);
  }

  function onWarmupEnded() {
    startWorkout();
  }

  // Every set starts with a rest, so the workout begins on the rest screen before set 1 of the first exercise.
  function startWorkout() {
    _exerciseIndex = 0;
    _setNumber = 1;
    transitionTo(FiveByFiveView.REST, WatchUi.SLIDE_LEFT);
  }

  function onRestEnded() {
    transitionTo(FiveByFiveView.EXERCISE, WatchUi.SLIDE_LEFT);
  }

  // Moves on to a rest before the next set; after the exercise's last set,
  // asks how hard it was before moving on to the next exercise.
  function onSetDone() {
    var exercise = _currentExercise() as Lang.Dictionary;
    if (_setNumber >= exercise[:sets]) {
      transitionTo(FiveByFiveView.EFFORT, WatchUi.SLIDE_LEFT);
      return;
    }
    _setNumber += 1;
    transitionTo(FiveByFiveView.REST, WatchUi.SLIDE_LEFT);
  }

  function _currentExercise() {
    var exercises = _workoutManager.getCurrentWorkoutExercises();
    return exercises[_exerciseIndex];
  }

  // Opened by holding Up on the rest screen (for the upcoming set) or the exercise screen.
  function onOpenExerciseSettings() {
    _settingsFromView = _currentView;
    transitionTo(FiveByFiveView.EXERCISE_SETTINGS, WatchUi.SLIDE_UP);
  }

  function onExerciseSettingsBack() {
    _showWorkoutView(_settingsFromView, WatchUi.SLIDE_DOWN);
  }

  function onExerciseSettingsSelection(option) {
    if (option == ExerciseSettingsOptions.WEIGHT) {
      var editView = new EditExerciseView(_workoutManager, method(:onExerciseWeightSaved), _currentExercise(), method(:onExerciseWeightEditCancelled));
      WatchUi.switchToView(editView, new FiveByFiveInputDelegate(editView), WatchUi.SLIDE_LEFT);
      _currentView = FiveByFiveView.EXERCISE_WEIGHT_EDIT;
    }
  }

  // The new weight is saved as the exercise's working weight, so it also applies
  // to future workouts. The rest and exercise views read it from the shared exercise.
  function onExerciseWeightSaved() {
    _showWorkoutView(_settingsFromView, WatchUi.SLIDE_DOWN);
  }

  function onExerciseWeightEditCancelled() {
    transitionTo(FiveByFiveView.EXERCISE_SETTINGS, WatchUi.SLIDE_RIGHT);
  }

  // Back from any workout view opens the pause menu.
  function onWorkoutBack() {
    _pausedFromView = _currentView;
    // No slide transition: the menu animates itself in as a drawer over the paused view.
    transitionTo(FiveByFiveView.WORKOUT_PAUSE_MENU, WatchUi.SLIDE_IMMEDIATE);
  }

  function onPauseMenuSelection(option) {
    if (option == WorkoutPauseMenuOptions.RESUME) {
      resumeWorkout();
    } else if (option == WorkoutPauseMenuOptions.SKIP_EXERCISE) {
      skipExercise();
    } else if (option == WorkoutPauseMenuOptions.FAIL_EXERCISE) {
      failCurrentExercise();
    } else if (option == WorkoutPauseMenuOptions.CANCEL_WORKOUT) {
      transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_RIGHT);
    }
  }

  // The cached instance of the view the pause menu was opened from, or null.
  function _pausedView() {
    return _cachedWorkoutView(_pausedFromView);
  }

  function _cachedWorkoutView(viewName) {
    if (viewName == FiveByFiveView.REST) {
      return _restView;
    }
    if (viewName == FiveByFiveView.EXERCISE) {
      return _exerciseView;
    }
    return null;
  }

  // Shows a workout view as it was left. It is shown directly instead of via
  // transitionTo, which would refresh it (and restart the rest timer).
  function _showWorkoutView(viewName, transition) {
    var view = _cachedWorkoutView(viewName);
    if (view == null) {
      return;
    }
    WatchUi.switchToView(view, new FiveByFiveInputDelegate(view), transition);
    _currentView = viewName;
  }

  // Slides the drawer out, then returns to the paused view.
  function resumeWorkout() {
    _pauseMenuView.closeDrawer(method(:showPausedView));
  }

  function showPausedView() {
    _showWorkoutView(_pausedFromView, WatchUi.SLIDE_IMMEDIATE);
  }

  // Easy adds the exercise's plate increment (the 5x5 progression: 2.5 kg / 5 lb,
  // 5 kg / 10 lb for deadlift) for next time; Hard keeps the weight; Failed keeps
  // it too, but three failures in a row deload it by 10%.
  function onEffortSelected(effort) {
    var exerciseName = (_currentExercise() as Lang.Dictionary)[:name];
    if (effort == EffortOptions.EASY) {
      _workoutManager.progressExercise(exerciseName);
    } else if (effort == EffortOptions.HARD) {
      _workoutManager.holdExercise(exerciseName);
    } else if (effort == EffortOptions.FAILED) {
      _workoutManager.failExercise(exerciseName);
    }
    _goToNextExercise();
  }

  // Skipping leaves the weight and failure count untouched (e.g. the equipment
  // was busy), unlike marking the exercise as failed.
  function skipExercise() {
    _goToNextExercise();
  }

  // Ends the exercise early as failed, e.g. when it's clear mid-exercise that the
  // remaining sets won't be completed. Counts the same as "Failed" on the effort screen.
  function failCurrentExercise() {
    _workoutManager.failExercise((_currentExercise() as Lang.Dictionary)[:name]);
    _goToNextExercise();
  }

  // Moves on to set 1 of the next exercise, starting with a rest.
  function _goToNextExercise() {
    _exerciseIndex += 1;
    _setNumber = 1;

    if (_exerciseIndex >= _workoutManager.getCurrentWorkoutExercises().size()) {
      // There is no workout summary view yet; finishing or skipping the last exercise ends the workout.
      transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_RIGHT);
      return;
    }
    transitionTo(FiveByFiveView.REST, WatchUi.SLIDE_LEFT);
  }

  function onWorkoutExercisesListBack() {
    var workoutMenuView = _getViewByName(FiveByFiveView.WORKOUT_MENU) as WorkoutMenuView;
    workoutMenuView.setSelectedItem("View Exercises");
    transitionTo(FiveByFiveView.WORKOUT_MENU, WatchUi.SLIDE_RIGHT);
  }

  function onEnterExerciseEdit(exercise) {
    var selectedExercise = exercise as Lang.Dictionary;
    var exerciseName = selectedExercise[:name] as Lang.String;
    var editExerciseView = new EditExerciseView(_workoutManager, method(:onExitExcerciseEdit), exercise, method(:onExitExcerciseEdit));

    WatchUi.switchToView(editExerciseView, new FiveByFiveInputDelegate(editExerciseView), WatchUi.SLIDE_LEFT);
    _currentView = FiveByFiveView.EDIT_EXERCISE;

    System.println("Starting edit for exercise: " + exerciseName);
  }

  function onExitExcerciseEdit() {
    transitionTo(FiveByFiveView.WORKOUT_EXERCISES_LIST, WatchUi.SLIDE_RIGHT);
  }

}
