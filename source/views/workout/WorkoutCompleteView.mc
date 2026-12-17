using Toybox.Graphics;
using Toybox.Lang;
using Toybox.WatchUi;

// Shown when the last exercise of a workout is done: the workout's duration at
// the top, then "Workout <name>" and "Complete". Same layout as ExerciseView,
// with the colors inverted. Start/Stop or Back leaves it.
class WorkoutCompleteView extends WatchUi.View {
  // Same vertical centers as ExerciseView, so the two screens line up.
  const DURATION_CENTER_RATIO = 0.2;
  const TITLE_BLOCK_CENTER_RATIO = 0.53;
  const MAX_TITLE_WIDTH_RATIO = 0.85;

  var _onDone;
  var _workoutName;
  var _durationMs;

  function initialize(onDone) {
    _onDone = onDone;
    _workoutName = "";
    _durationMs = 0;

    View.initialize();
  }

  // durationMs is fixed when the workout ends, so the time shown doesn't keep running.
  function setResult(workoutName, durationMs) {
    _workoutName = workoutName;
    _durationMs = durationMs;
    WatchUi.requestUpdate();
  }

  function onUpdate(dc) {
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
    dc.clear();

    var width = dc.getWidth();
    var height = dc.getHeight();
    var centerX = width / 2;

    var titleText = "Workout " + _workoutName;
    var titleFont = FiveByFiveDrawing.fitFont(dc, titleText, (width * MAX_TITLE_WIDTH_RATIO).toNumber(), [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL]);
    var subtitleFont = Graphics.FONT_MEDIUM;

    var titleHeight = dc.getFontHeight(titleFont);
    var subtitleHeight = dc.getFontHeight(subtitleFont);
    var titleY = (height * TITLE_BLOCK_CENTER_RATIO).toNumber() - ((titleHeight + subtitleHeight) / 2);

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, (height * DURATION_CENTER_RATIO).toNumber(), Graphics.FONT_MEDIUM, FiveByFiveTimeFormat.formatElapsed(_durationMs), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    dc.drawText(centerX, titleY, titleFont, titleText, Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, titleY + titleHeight, subtitleFont, "Complete", Graphics.TEXT_JUSTIFY_CENTER);
  }

  function handleStartStopPress() {
    _onDone.invoke();
  }

  function handleUpPress() {
  }

  function handleDownPress() {
  }

  function handleBackPress() {
    _onDone.invoke();
    return true;
  }
}
