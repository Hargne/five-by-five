using Toybox.Graphics;
using Toybox.Lang;
using Toybox.WatchUi;

// A set in progress: the set number at the top, then the exercise and its weight.
class ExerciseView extends WatchUi.View {
  // Fraction of the screen width the exercise name may use before falling back
  // to a smaller font (long names like "Overhead Press").
  const MAX_NAME_WIDTH_RATIO = 0.85;
  // Vertical centers, as fractions of the screen height, taken from the mockup.
  const SET_COUNT_CENTER_RATIO = 0.2;
  const NAME_BLOCK_CENTER_RATIO = 0.53;

  var _workoutManager;
  var _onBack;
  var _onSetDone;
  var _onOpenSettings;
  var _exercise;
  var _setNumber;

  function initialize(workoutManager) {
    _workoutManager = workoutManager;
    _onBack = null;
    _onSetDone = null;
    _onOpenSettings = null;
    _exercise = null;
    _setNumber = 1;

    View.initialize();
  }

  function assignOnBackHandler(onBack) {
    _onBack = onBack;
  }

  // Called when Start/Stop is pressed to finish the set.
  function assignOnSetDoneHandler(onSetDone) {
    _onSetDone = onSetDone;
  }

  // Called when Up is held, to open the exercise settings.
  function assignOnOpenSettingsHandler(onOpenSettings) {
    _onOpenSettings = onOpenSettings;
  }

  function startSet(exercise, setNumber) {
    _exercise = exercise;
    _setNumber = setNumber;
    WatchUi.requestUpdate();
  }

  function onUpdate(dc) {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.clear();

    if (_exercise == null) {
      return;
    }
    var exercise = _exercise as Lang.Dictionary;

    var width = dc.getWidth();
    var height = dc.getHeight();
    var centerX = width / 2;

    var setCountFont = Graphics.FONT_MEDIUM;
    var weightFont = Graphics.FONT_MEDIUM;
    var nameText = exercise[:name] as Lang.String;
    var nameFont = FiveByFiveDrawing.fitFont(dc, nameText, (width * MAX_NAME_WIDTH_RATIO).toNumber(), [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL]);

    var nameHeight = dc.getFontHeight(nameFont);
    var weightHeight = dc.getFontHeight(weightFont);
    var nameY = (height * NAME_BLOCK_CENTER_RATIO).toNumber() - ((nameHeight + weightHeight) / 2);
    var weightY = nameY + nameHeight;

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, (height * SET_COUNT_CENTER_RATIO).toNumber(), setCountFont, _setNumber + " / " + exercise[:sets], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    dc.drawText(centerX, nameY, nameFont, nameText, Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, weightY, weightFont, _workoutManager.getExerciseWeight(exercise), Graphics.TEXT_JUSTIFY_CENTER);
  }

  function handleStartStopPress() {
    if (_onSetDone != null) {
      _onSetDone.invoke();
    }
  }

  function handleUpPress() {
  }

  function handleUpHold() {
    if (_onOpenSettings != null) {
      _onOpenSettings.invoke();
    }
  }

  function handleDownPress() {
  }

  function handleBackPress() {
    if (_onBack != null) {
      _onBack.invoke();
    }
    // Always consumed, so Back never exits the app mid-workout.
    return true;
  }
}
