using Toybox.Lang;

module WorkoutPauseMenuOptions {
  const RESUME = :RESUME;
  const SKIP_EXERCISE = :SKIP_EXERCISE;
  const FAIL_EXERCISE = :FAIL_EXERCISE;
  const CANCEL_WORKOUT = :CANCEL_WORKOUT;
}

// Shown when Back is pressed during a workout.
class WorkoutPauseMenuView extends ListMenuViewTemplate {
  // Resume is first and selected on open, so Back followed by an accidental
  // Start/Stop press never skips or ends anything. Reorder here if needed.
  const OPTIONS = [
    [WorkoutPauseMenuOptions.RESUME, "Resume"],
    [WorkoutPauseMenuOptions.SKIP_EXERCISE, "Skip Exercise"],
    [WorkoutPauseMenuOptions.FAIL_EXERCISE, "Fail Exercise"],
    [WorkoutPauseMenuOptions.CANCEL_WORKOUT, "Cancel Workout"]
  ];

  var _onOptionSelected;

  function initialize(onOptionSelected) {
    var titles = [];
    for (var i = 0; i < OPTIONS.size(); i += 1) {
      titles.add((OPTIONS[i] as Lang.Array)[1]);
    }
    ListMenuViewTemplate.initialize(titles);

    _onOptionSelected = onOptionSelected;
    assignOnSelectHandler(method(:selectMenuItem));
  }

  function selectMenuItem(selectedIndex, selectedTitle) {
    _onOptionSelected.invoke((OPTIONS[selectedIndex] as Lang.Array)[0]);
  }
}
