using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

class WarmupView extends WatchUi.View {
  var _onWarmupEnded;
  var _onBack;
  var _isRunning;
  var _startedAt;
  var _tickTimer;

  function initialize(onWarmupEnded) {
    _onWarmupEnded = onWarmupEnded;
    _onBack = null;
    _isRunning = false;
    _startedAt = null;
    _tickTimer = new Timer.Timer();

    View.initialize();
  }

  function assignOnBackHandler(onBack) {
    _onBack = onBack;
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
    var gap = (height * 0.05).toNumber();

    var titleHeight = dc.getFontHeight(titleFont);
    var elapsedHeight = dc.getFontHeight(elapsedFont);
    var blockHeight = titleHeight + gap + elapsedHeight;

    var titleY = centerY - (blockHeight / 2);
    var elapsedY = titleY + titleHeight + gap;

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, titleY, titleFont, "Warmup", Graphics.TEXT_JUSTIFY_CENTER);
    dc.drawText(centerX, elapsedY, elapsedFont, getElapsedText(), Graphics.TEXT_JUSTIFY_CENTER);
  }

  function getElapsedText() {
    if (_startedAt == null) {
      return "--:--";
    }

    var elapsedSeconds = (System.getTimer() - _startedAt) / 1000;
    var minutes = elapsedSeconds / 60;
    var seconds = elapsedSeconds % 60;
    return minutes.format("%02d") + ":" + seconds.format("%02d");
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
