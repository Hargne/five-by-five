using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

// Rest between sets. The top (black) half shows the current activity and how long
// the rest has lasted; the bottom (white) half previews the upcoming set.
class RestView extends WatchUi.View {
  // Fraction of the screen width the upcoming exercise name may use before
  // falling back to a smaller font (long names like "Overhead Press 1/5").
  const MAX_NAME_WIDTH_RATIO = 0.8;
  // Cap/digit height as a fraction of a font's ascent (Roboto is ~0.77).
  // Raise it if the title + timer pair still sits too high, lower it if too low.
  const CAP_HEIGHT_RATIO = 0.75;

  var _workoutManager;
  var _onBack;
  var _onRestEnded;
  var _onOpenSettings;
  var _nextExercise;
  var _nextSetNumber;
  var _startedAt;
  var _tickTimer;

  function initialize(workoutManager) {
    _workoutManager = workoutManager;
    _onBack = null;
    _onRestEnded = null;
    _onOpenSettings = null;
    _nextExercise = null;
    _nextSetNumber = 1;
    _startedAt = System.getTimer();
    _tickTimer = new Timer.Timer();

    View.initialize();
  }

  function assignOnBackHandler(onBack) {
    _onBack = onBack;
  }

  // Called when Start/Stop is pressed, to begin the upcoming set.
  function assignOnRestEndedHandler(onRestEnded) {
    _onRestEnded = onRestEnded;
  }

  // Called when Up is held, to open the settings for the upcoming exercise.
  function assignOnOpenSettingsHandler(onOpenSettings) {
    _onOpenSettings = onOpenSettings;
  }

  // Starts a new rest before the given set; the rest timer starts immediately.
  function startRest(nextExercise, nextSetNumber) {
    _nextExercise = nextExercise;
    _nextSetNumber = nextSetNumber;
    _startedAt = System.getTimer();
    WatchUi.requestUpdate();
  }

  function onShow() {
    _tickTimer.start(method(:onTick), 1000, true);
  }

  function onHide() {
    _tickTimer.stop();
  }

  function onTick() {
    WatchUi.requestUpdate();
  }

  function onUpdate(dc) {
    var width = dc.getWidth();
    var height = dc.getHeight();
    var centerX = width / 2;
    var dividerY = height / 2;

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.clear();
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
    dc.fillRectangle(0, dividerY, width, height - dividerY);

    _drawCurrentActivity(dc, centerX, dividerY);
    _drawUpcomingSet(dc, width, height, centerX, dividerY);
  }

  function _drawCurrentActivity(dc, centerX, dividerY) {
    var titleFont = Graphics.FONT_MEDIUM;
    var elapsedFont = Graphics.FONT_NUMBER_MEDIUM;
    var gap = (dividerY * 0.04).toNumber();

    // Center the visible text (top of "Rest" to the bottom of the digits) in the
    // top half, rather than the font line boxes, which carry empty space above
    // capitals and below digits and would push the pair off-center.
    var titleInk = _inkBounds(dc, titleFont);
    var elapsedInk = _inkBounds(dc, elapsedFont);
    var titleInkHeight = titleInk[1] - titleInk[0];
    var elapsedInkHeight = elapsedInk[1] - elapsedInk[0];
    var inkTop = (dividerY - (titleInkHeight + gap + elapsedInkHeight)) / 2;

    var titleY = inkTop - titleInk[0];
    var elapsedY = inkTop + titleInkHeight + gap - elapsedInk[0];

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, titleY, titleFont, "Rest", Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, elapsedY, elapsedFont, FiveByFiveTimeFormat.formatElapsed(System.getTimer() - _startedAt), Graphics.TEXT_JUSTIFY_CENTER);
  }

  function _drawUpcomingSet(dc, width, height, centerX, dividerY) {
    if (_nextExercise == null) {
      return;
    }
    var exercise = _nextExercise as Lang.Dictionary;

    var labelFont = Graphics.FONT_TINY;
    var weightFont = Graphics.FONT_SMALL;
    var nameText = exercise[:name] + " " + _nextSetNumber + "/" + exercise[:sets];
    var nameFont = FiveByFiveDrawing.fitFont(dc, nameText, (width * MAX_NAME_WIDTH_RATIO).toNumber(), [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY]);
    var weightText = _workoutManager.getExerciseWeight(exercise);

    var labelHeight = dc.getFontHeight(labelFont);
    var nameHeight = dc.getFontHeight(nameFont);
    var weightHeight = dc.getFontHeight(weightFont);
    var blockHeight = labelHeight + nameHeight + weightHeight;

    // Slightly above the middle of the bottom half, since the round screen narrows toward the bottom.
    var blockCenterY = dividerY + ((height - dividerY) * 0.45).toNumber();
    var labelY = blockCenterY - (blockHeight / 2);
    var nameY = labelY + labelHeight;
    var weightY = nameY + nameHeight;

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, labelY, labelFont, "Next", Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, nameY, nameFont, nameText, Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, weightY, weightFont, weightText, Graphics.TEXT_JUSTIFY_CENTER);
  }

  // Approximate vertical extent of capitals/digits within a line drawn at y = 0,
  // as [top, bottom]. Neither "Rest" nor the timer has descenders, so the ink
  // ends at the baseline and starts roughly a cap height above it.
  function _inkBounds(dc, font) {
    var ascent = dc.getFontAscent(font);
    var capHeight = (ascent * CAP_HEIGHT_RATIO).toNumber();
    return [ascent - capHeight, ascent];
  }

  function handleStartStopPress() {
    if (_onRestEnded != null) {
      _onRestEnded.invoke();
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
