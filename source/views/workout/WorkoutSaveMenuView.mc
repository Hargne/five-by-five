using Toybox.Lang;

module WorkoutSaveMenuOptions {
  const SAVE = :SAVE;
  const DISCARD = :DISCARD;
}

// Shown from the workout complete screen: save or discard the finished workout.
class WorkoutSaveMenuView extends ListMenuViewTemplate {
  // Save is first and selected on open, so a quick double press never discards.
  const OPTIONS = [
    [WorkoutSaveMenuOptions.SAVE, "Save"],
    [WorkoutSaveMenuOptions.DISCARD, "Discard"]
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
