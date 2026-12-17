using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Math;
using Toybox.Timer;
using Toybox.WatchUi;
using Toybox.System;

module FiveByFiveInputType {
  const NUMERIC = :NUMERIC;
  const TIME = :TIME;
}

class InputViewTemplate extends WatchUi.View {
  var _title;
  var _type;
  var minValue = 0;
  var maxValue = 0;
  var _onSelect;
  var _onCancel;

  var _currentValue = 0;
  var _parts = [];
  var _currentlyEditingPartIndex = 0;
  var _decimalPlaces = 1;
  // How far one Up/Down press moves the decimal part, in units of the last
  // decimal place (e.g. 25 with 2 places steps by 0.25). Null steps by the digit
  // being edited (0.1 for the first decimal).
  var _decimalStepUnits = null;

  var _editFont = Graphics.FONT_NUMBER_HOT;
  var _nonEditFont = Graphics.FONT_NUMBER_MILD;
  // Color of the next/previous values shown above and below the edited value.
  var _stepPreviewColor = Graphics.COLOR_LT_GRAY;
  // FONT_NUMBER_MILD is the smallest number font, so the previews use a regular text font.
  var _stepPreviewFont = Graphics.FONT_MEDIUM;
  const STEP_PREVIEW_GAP = 4;

  // Garmin's built-in fonts (FONT_NUMBER_* especially) report a getFontHeight() that
  // includes headroom above the visible digit ink, so centering by the full height
  // renders the digits slightly low. Nudge upward by this fraction of the font height
  // to compensate. The headroom differs per device font, so the ratio is a resource
  // (resources/fontMetrics) with per-device overrides; tune by eye in the simulator.
  var _numberFontTopPaddingRatio;

  function initialize(title, type, startValue, onSelect, onCancel) {
    _title = title;
    _type = type;
    _currentValue = startValue;
    _onSelect = onSelect;
    _onCancel = onCancel;
    _numberFontTopPaddingRatio = WatchUi.loadResource(Rez.JsonData.NumberFontTopPadding);

    View.initialize();
  }

  function setTitle(title) {
    _title = title;
    WatchUi.requestUpdate();
  }

  function onUpdate(dc) {
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
    dc.clear();

    var width = dc.getWidth();
    var height = dc.getHeight();
    var centerX = width / 2;
    var centerY = height / 2;

    var selectedHeight = height * 0.40;
    var normalHeight = height * 0.30;

    var titleHeight = ((height - selectedHeight) / 2).toNumber();
    var titleFont = Graphics.FONT_TINY;
    var titleTextHeight = dc.getFontHeight(titleFont);
    var selectedCenterY = 0;

    // Title
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.drawText(centerX, ((titleHeight - titleTextHeight) / 2) + (titleHeight * 0.10), titleFont, _title, Graphics.TEXT_JUSTIFY_CENTER);

    // Background
    var backgroundHeight = height - titleHeight;
    var backgroundY = titleHeight;
    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    dc.fillRectangle(0, backgroundY, width, backgroundHeight);

    // Current Value

    _parts = extractParts(_currentValue);

    var editedValue = _parts[_currentlyEditingPartIndex];
    var editedValueWidth = dc.getTextWidthInPixels(editedValue, _editFont);
    var editedValueFontHeight = dc.getFontHeight(_editFont);
    var editedValueVerticalNudge = (editedValueFontHeight * _numberFontTopPaddingRatio).toNumber();
    var editedValueY = backgroundY + (backgroundHeight / 2) - (editedValueFontHeight / 2) - editedValueVerticalNudge;
    var editedValueX = centerX;

    var delimiter = getDelimiter();

    var leftValue = (_currentlyEditingPartIndex > 0) ? _parts[_currentlyEditingPartIndex - 1] + delimiter + " " : null;
    var leftValueX = editedValueX - (editedValueWidth / 2);
    var leftValueY = editedValueY + (editedValueFontHeight - dc.getFontHeight(_nonEditFont)) / 2;

    var rightValue = (_currentlyEditingPartIndex < _parts.size() - 1) ? " " + delimiter + _parts[_currentlyEditingPartIndex + 1] : null;
    var rightValueWidth = (rightValue != null) ? dc.getTextWidthInPixels(rightValue, _nonEditFont) : 0;
    var rightValueX = editedValueX + (editedValueWidth / 2) + (rightValueWidth / 2);
    var rightValueY = editedValueY + (editedValueFontHeight - dc.getFontHeight(_nonEditFont)) / 2;

    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    if (leftValue != null) {
      dc.drawText(leftValueX, leftValueY, _nonEditFont, leftValue, Graphics.TEXT_JUSTIFY_RIGHT);
    }
    dc.drawText(editedValueX, editedValueY, _editFont, editedValue, Graphics.TEXT_JUSTIFY_CENTER);
    if (rightValue != null) {
      dc.drawText(rightValueX, rightValueY, _nonEditFont, rightValue, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Draw a line under the current value to indicate that it's editable.
    var lineY = editedValueY + editedValueFontHeight;
    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
    dc.setPenWidth(2);
    dc.drawLine(editedValueX - (editedValueWidth / 2) - 10, lineY, editedValueX + (editedValueWidth / 2) + 10, lineY);
    dc.drawLine(editedValueX - (editedValueWidth / 2) - 10, lineY - 10, editedValueX - (editedValueWidth / 2) - 10, lineY);
    dc.drawLine(editedValueX + (editedValueWidth / 2) + 10, lineY - 10, editedValueX + (editedValueWidth / 2) + 10, lineY);
    dc.setPenWidth(1);

    // Preview the value an up press (above) or down press (below) would give; hidden when not possible.
    var stepPreviewFontHeight = dc.getFontHeight(_stepPreviewFont);
    dc.setColor(_stepPreviewColor, Graphics.COLOR_TRANSPARENT);
    var increasedValue = getSteppedValue(1);
    if (increasedValue != null) {
      var increasedText = extractParts(increasedValue)[_currentlyEditingPartIndex];
      var increasedY = editedValueY + editedValueVerticalNudge - stepPreviewFontHeight - STEP_PREVIEW_GAP;
      dc.drawText(editedValueX, increasedY, _stepPreviewFont, increasedText, Graphics.TEXT_JUSTIFY_CENTER);
    }
    var decreasedValue = getSteppedValue(-1);
    if (decreasedValue != null) {
      var decreasedText = extractParts(decreasedValue)[_currentlyEditingPartIndex];
      dc.drawText(editedValueX, lineY + (STEP_PREVIEW_GAP * 3), _stepPreviewFont, decreasedText, Graphics.TEXT_JUSTIFY_CENTER);
    }
  }

  function extractParts(value) {
    if (_type == FiveByFiveInputType.NUMERIC) {
      // Grab the current value as two variables: the integer part and the decimal part,
      // zero-padded so its length always matches _decimalPlaces (e.g. 2 places -> "05").
      var integerPart = value.toNumber();
      var decimalMultiplier = Math.pow(10, _decimalPlaces).toNumber();
      var decimalPart = Math.round((value - integerPart) * decimalMultiplier).toNumber().format("%0" + _decimalPlaces.toString() + "d");
      var integerText = integerPart.toString();
      var decimalText = decimalPart.toString();
      return [integerText, decimalText];
    }
    return [];
  }

  function getDelimiter() {
    switch (_type) {
      case FiveByFiveInputType.TIME:
        return ":";
      default:
        return ".";
    }
  }

  function handleDownPress() {
    stepCurrentValue(-1);
  }

  function handleUpPress() {
    stepCurrentValue(1);
  }

  function stepCurrentValue(direction) {
    var newValue = getSteppedValue(direction);
    if (newValue == null) {
      return;
    }
    _currentValue = newValue;
    WatchUi.requestUpdate();
  }

  // Returns the value after stepping only the part being edited: the integer part by 1, or the
  // decimal part by its digit (0.1 for the first decimal), leaving the other part unchanged.
  // Returns null when the step is not possible.
  function getSteppedValue(direction) {
    // Work in whole units of the smallest decimal (e.g. tenths) to avoid float drift.
    var unitsPerInteger = Math.pow(10, _decimalPlaces).toNumber();
    var integerPart = _currentValue.toNumber();
    var decimalUnits = Math.round((_currentValue - integerPart) * unitsPerInteger).toNumber();

    if (_currentlyEditingPartIndex == 0) {
      integerPart += direction;
    } else {
      // Only the decimal part changes; it stops at 0 and 9 instead of carrying into the integer.
      var stepUnits = (_decimalStepUnits != null) ? _decimalStepUnits : Math.pow(10, _decimalPlaces - _currentlyEditingPartIndex).toNumber();
      decimalUnits += direction * stepUnits;
      if (decimalUnits < 0 || decimalUnits >= unitsPerInteger) {
        return null;
      }
    }

    // A step that would pass a limit is ignored, so the other part is never changed to fit.
    var newValue = integerPart + decimalUnits.toFloat() / unitsPerInteger;
    if (newValue < minValue || newValue > maxValue) {
      return null;
    }
    return newValue;
  }

  function handleStartStopPress() {
    if (_currentlyEditingPartIndex < _parts.size() - 1) {
      _currentlyEditingPartIndex += 1;
      WatchUi.requestUpdate();
      return;
    }
    
    if (_onSelect == null) {
      return;
    }
    _onSelect.invoke(_currentValue);
  }

  function handleBackPress() {
    if (_currentlyEditingPartIndex > 0) {
      _currentlyEditingPartIndex -= 1;
      WatchUi.requestUpdate();
      return true;
    }

    if (_onCancel == null) {
      return false;
    }

    _onCancel.invoke();
    return true;
  }

  function roundToDecimals(value) {
    var multiplier = Math.pow(10, _decimalPlaces);
    return Math.round(value * multiplier) / multiplier;
  }
}