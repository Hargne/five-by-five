using Toybox.Lang;

class WarmupSelectionView extends SelectionViewTemplate {
  var _workoutManager;
  var _onWarmupSelect;

  function initialize(workoutManager, onWarmupSelect) {
    SelectionViewTemplate.initialize("Warmup?", [["Yes"], ["No"]]);

    _workoutManager = workoutManager;
    _onWarmupSelect = onWarmupSelect;
    assignOnSelectHandler(method(:selectWarmup));
  }

  function selectWarmup(selectedIndex, selectedOption) {
    if (_onWarmupSelect != null) {
      _onWarmupSelect.invoke(selectedIndex);
    }
  }

}
