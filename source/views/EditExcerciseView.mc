using Toybox.Lang;

class EditExerciseView extends InputViewTemplate {
  var _workoutManager;
  var _exercise as Lang.Dictionary;
  var _onLeave;

  // onLeave is called after saving, onCancel when Back leaves without saving.
  function initialize(workoutManager, onLeave, exercise, onCancel) {
    _exercise = exercise as Lang.Dictionary;
    _onLeave = onLeave;

    InputViewTemplate.initialize(
      _exercise[:name],
      FiveByFiveInputType.NUMERIC,
      _exercise[:weight],
      method(:handleSetWeight),
      onCancel
    );
    _workoutManager = workoutManager;
    maxValue = 999;

    // "Hard" adds half an increment, which in kg gives weights like 61.25 kg,
    // so kg weights are edited in quarter-kilo steps (lb halves stay at 0.5).
    if ("kg".equals(workoutManager.getUnit())) {
      _decimalPlaces = 2;
      _decimalStepUnits = 25;
    }
  }

  function handleSetWeight(newWeight) {
    System.println("Setting weight for exercise: " + _exercise[:name] + " to: " + newWeight);
    _workoutManager.editExerciseWeight(_exercise[:name], newWeight);

    if (_onLeave == null) {
      return false;
    }
    _onLeave.invoke();
    return true;
  }
}