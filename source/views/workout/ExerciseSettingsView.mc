using Toybox.Lang;

module ExerciseSettingsOptions {
  const WEIGHT = :WEIGHT;
}

// Settings for the exercise in progress, opened by holding Up on the exercise screen.
class ExerciseSettingsView extends SelectionViewTemplate {
  var _workoutManager;
  var _onOptionSelected;

  function initialize(workoutManager, onOptionSelected) {
    SelectionViewTemplate.initialize("Settings", []);

    _workoutManager = workoutManager;
    _onOptionSelected = onOptionSelected;
    assignOnSelectHandler(method(:selectOption));
  }

  // Refreshes the options for the exercise, showing its current weight under "Weight".
  function setExercise(exercise) {
    var currentExercise = exercise as Lang.Dictionary;
    setOptions([
      ["Weight", _workoutManager.getExerciseWeight(currentExercise)]
    ]);
    setSelectedIndex(0);
  }

  function selectOption(selectedIndex, selectedOption) {
    if (selectedIndex == 0) {
      _onOptionSelected.invoke(ExerciseSettingsOptions.WEIGHT);
    }
  }
}
