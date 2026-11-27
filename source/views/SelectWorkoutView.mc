using Toybox.Lang;

class SelectWorkoutView extends SelectionViewTemplate {
  var _workoutManager;
  var _onWorkoutSelected;

  function initialize(workoutManager, onWorkoutSelected) {
    SelectionViewTemplate.initialize("Select Workout", getWorkoutOptions(workoutManager));

    _workoutManager = workoutManager;
    _onWorkoutSelected = onWorkoutSelected;
    assignOnSelectHandler(method(:selectWorkout));
  }

  function selectWorkout(selectedIndex, selectedOption) {
    if (selectedIndex == 0) {
      _workoutManager.selectWorkout("A");
    } else {
      _workoutManager.selectWorkout("B");
    }
    // Invoke parent method
    if (_onWorkoutSelected != null) {
      _onWorkoutSelected.invoke();
    }
  }
}

function getWorkoutOptions(workoutManager) {
  var workouts = workoutManager.getWorkouts() as Lang.Array;
  var workoutOptions = [];
  for (var i = 0; i < workouts.size(); i += 1) {
    var workout = workouts[i] as Lang.Dictionary;
    var excercises = workout[:exercises] as Lang.Array;
    var excerciseNames = "";
    for (var j = 0; j < excercises.size(); j += 1) {
      var exercise = excercises[j] as Lang.Dictionary;
      excerciseNames += exercise[:name];
      if (j < excercises.size() - 1) {
        excerciseNames += ", ";
      }
    }
    workoutOptions.add([workout[:name], excerciseNames]);
  }

  return workoutOptions;
}
