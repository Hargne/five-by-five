using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

class WarmupView extends WatchUi.View {
  var _onWarmupEnded;
  var _onBack;
  var _onWarmupStarted;
  var _isRunning;
  var _startedAt;
  var _tickTimer;

  function initialize(onWarmupEnded) {
    _onWarmupEnded = onWarmupEnded;
    _onBack = null;
    _onWarmupStarted = null;
    _isRunning = false;
    _startedAt = null;
    _tickTimer = new Timer.Timer();

    View.initialize();
  }

  function assignOnBackHandler(onBack) {
    _onBack = onBack;
  }

  // Called when Start/Stop starts the warmup timer.
  function assignOnWarmupStartedHandler(onWarmupStarted) {
    _onWarmupStarted = onWarmupStarted;
  }

  // Called every time this view is navigated to, so a new warmup always starts
  // from "--:--" rather than resuming whatever a previously abandoned one left behind.
  function reset() {
    _isRunning = false;
    _startedAt = null;
    _tickTimer.stop();
    WatchUi.requestUpdate();
  }

  function onHide() {
    _tickTimer.stop();
  }

  function onShow() {
    if (_isRunning) {
      _tickTimer.start(method(:onTick), 1000, true);
    }
  }

  function onTick() {
    WatchUi.requestUpdate();
  }

  function onUpdate(dc) {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.clear();

    var width = dc.getWidth();
    var height = dc.getHeight();
    var centerX = width / 2;
    var centerY = height / 2;

    var titleFont = Graphics.FONT_TINY;
    var elapsedFont = Graphics.FONT_NUMBER_MEDIUM;
    var hintFont = Graphics.FONT_XTINY;
    var gap = (height * 0.05).toNumber();

    var titleHeight = dc.getFontHeight(titleFont);
    var elapsedHeight = dc.getFontHeight(elapsedFont);
    var hintHeight = dc.getFontHeight(hintFont);
    var blockHeight = titleHeight + gap + elapsedHeight + gap + hintHeight;

    var titleY = centerY - (blockHeight / 2);
    var elapsedY = titleY + titleHeight + gap;
    var hintY = elapsedY + elapsedHeight + gap;

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, titleY, titleFont, "Warmup", Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, elapsedY, elapsedFont, getElapsedText(), Graphics.TEXT_JUSTIFY_CENTER);

    dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, hintY, hintFont, getHintText(), Graphics.TEXT_JUSTIFY_CENTER);
  }

  // System.getTimer() when the warmup was started, or null if it hasn't been.
  function getStartedAt() {
    return _startedAt;
  }

  function getHintText() {
    return _isRunning ? "STOP to end" : "START to begin";
  }

  function getElapsedText() {
    if (_startedAt == null) {
      return "--:--";
    }

    return FiveByFiveTimeFormat.formatElapsed(System.getTimer() - _startedAt);
  }

  // The lap key doubles as the device's start/stop button; first press starts
  // the warmup, the next press while running ends it.
  function handleLapPress() {
    if (!_isRunning) {
      start();
      return;
    }
    stop();
  }

  function start() {
    _isRunning = true;
    _startedAt = System.getTimer();
    _tickTimer.start(method(:onTick), 1000, true);
    WatchUi.requestUpdate();

    if (_onWarmupStarted != null) {
      _onWarmupStarted.invoke();
    }
  }

  function stop() {
    _isRunning = false;
    _tickTimer.stop();

    if (_onWarmupEnded != null) {
      _onWarmupEnded.invoke();
    }
  }

  function handleDownPress() {
  }

  function handleUpPress() {
  }

  function handleBackPress() {
    _tickTimer.stop();

    if (_onBack == null) {
      return false;
    }
    _onBack.invoke();
    return true;
  }
}
