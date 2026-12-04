using Toybox.Lang;

module EffortOptions {
  const EASY = :EASY;
  const HARD = :HARD;
  const FAILED = :FAILED;
}

// Asked after the last set of an exercise; the answer decides next time's weight.
class EffortView extends SelectionViewTemplate {
  const OPTIONS = [
    [EffortOptions.EASY, "Easy"],
    [EffortOptions.HARD, "Hard"],
    [EffortOptions.FAILED, "Failed"]
  ];

  var _workoutManager;
  var _onEffortSelected;

  function initialize(workoutManager, onEffortSelected) {
    SelectionViewTemplate.initialize("Effort", []);

    _workoutManager = workoutManager;
    _onEffortSelected = onEffortSelected;
    assignOnSelectHandler(method(:selectEffort));
  }

  // Refreshes the options for the exercise just finished. Only "Failed" gets a
  // description, since its effect (the 3-strikes deload) isn't obvious.
  function setExercise(exercise) {
    var exerciseName = (exercise as Lang.Dictionary)[:name];
    var options = [];
    for (var i = 0; i < OPTIONS.size(); i += 1) {
      var option = OPTIONS[i] as Lang.Array;
      if (option[0] == EffortOptions.FAILED) {
        options.add([option[1], _failedDescription(exerciseName)]);
      } else {
        options.add([option[1]]);
      }
    }
    setOptions(options);
    setSelectedIndex(0);
  }

  // Kept encouraging rather than counting failures: either the same weight
  // again, or (on the failure that triggers a deload) the lighter weight.
  function _failedDescription(exerciseName) {
    if (_workoutManager.nextFailureDeloads(exerciseName)) {
      return "Deload to " + _workoutManager.formatWeight(_workoutManager.getDeloadWeight(exerciseName));
    }
    return "Try again next time";
  }

  function selectEffort(selectedIndex, selectedOption) {
    _onEffortSelected.invoke((OPTIONS[selectedIndex] as Lang.Array)[0]);
  }
}
