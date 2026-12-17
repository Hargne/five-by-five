using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Math;
using Toybox.System;
using Toybox.Timer;
using Toybox.WatchUi;

// A white, title-less menu: the selected option is large, black and centered,
// with its neighbours shown smaller in gray above and below it. Up/Down move the
// selection (the list scrolls so the selected option stays centered) and
// Start/Stop selects it.
//
// With a background view set (setBackgroundView), the menu is a drawer: it draws
// that view first, then slides a white panel in from the right that leaves a strip
// of the background visible on the left. Connect IQ views can't be layered, so the
// background is drawn by calling its onUpdate from here.
class ListMenuViewTemplate extends WatchUi.View {
  // Vertical distance between option centers, as a fraction of the screen height.
  const ROW_SPACING_RATIO = 0.24;
  // Width of the background strip left visible when the drawer is open.
  const DRAWER_STRIP_RATIO = 0.10;
  // Gap between the drawer's left edge (or the screen edge) and the option text.
  const TEXT_LEFT_PADDING_RATIO = 0.05;
  // Minimum gap between the option text and the screen's right edge.
  const TEXT_RIGHT_MARGIN_RATIO = 0.04;
  // Largest font first; an option drops to the next font until it fits.
  const SELECTED_FONTS = [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY];
  const UNSELECTED_FONTS = [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY];
  // Width of the dark edge drawn along the drawer's left side.
  const DRAWER_EDGE_WIDTH = 3;
  // 50 ms is the shortest timer period Connect IQ allows on most devices.
  const ANIMATION_INTERVAL_MS = 50;
  const ANIMATION_STEPS = 5;

  var _options;
  var _selectedIndex;
  var _onSelect;
  var _onBack;

  var _backgroundView;
  // 0.0 = drawer fully off screen to the right, 1.0 = fully open.
  var _drawerProgress;
  var _animationTimer;
  var _animationStep;
  var _isClosing;
  var _onClosed;

  // options: array of option titles (strings).
  function initialize(options) {
    _options = options as Lang.Array;
    _selectedIndex = 0;
    _onSelect = null;
    _onBack = null;

    _backgroundView = null;
    _drawerProgress = 1.0;
    _animationTimer = new Timer.Timer();
    _animationStep = 0;
    _isClosing = false;
    _onClosed = null;

    View.initialize();
  }

  function setSelectedIndex(index) {
    var options = _options as Lang.Array;
    if (index < 0 || index >= options.size()) {
      System.println("Invalid index: " + index);
      return;
    }
    _selectedIndex = index;
    WatchUi.requestUpdate();
  }

  function assignOnSelectHandler(onSelect) {
    _onSelect = onSelect;
  }

  function assignOnBackHandler(onBack) {
    _onBack = onBack;
  }

  // The view shown behind the drawer, or null for a plain full-screen menu.
  function setBackgroundView(view) {
    _backgroundView = view;
  }

  // Slides the drawer in each time the menu is shown.
  function onShow() {
    if (_backgroundView == null) {
      _drawerProgress = 1.0;
      return;
    }
    _isClosing = false;
    _onClosed = null;
    _drawerProgress = 0.0;
    _startAnimation();
  }

  function onHide() {
    _animationTimer.stop();
  }

  // Slides the drawer out, then invokes onClosed (which should switch views).
  function closeDrawer(onClosed) {
    if (_backgroundView == null) {
      onClosed.invoke();
      return;
    }
    _isClosing = true;
    _onClosed = onClosed;
    _startAnimation();
  }

  function _startAnimation() {
    _animationStep = 0;
    _animationTimer.stop();
    _animationTimer.start(method(:onAnimationTick), ANIMATION_INTERVAL_MS, true);
  }

  function onAnimationTick() {
    _animationStep += 1;
    var t = _animationStep.toFloat() / ANIMATION_STEPS;
    if (t > 1.0) {
      t = 1.0;
    }
    // Ease out when opening (fast then settling), ease in when closing.
    _drawerProgress = _isClosing ? 1.0 - (t * t) : 1.0 - Math.pow(1.0 - t, 2);
    WatchUi.requestUpdate();

    if (_animationStep >= ANIMATION_STEPS) {
      _animationTimer.stop();
      if (_isClosing && _onClosed != null) {
        var onClosed = _onClosed;
        _onClosed = null;
        onClosed.invoke();
      }
    }
  }

  function _isAnimating() {
    return _backgroundView != null && (_isClosing || _drawerProgress < 1.0);
  }

  function onUpdate(dc) {
    var width = dc.getWidth();
    var height = dc.getHeight();
    var drawerX = 0;
    var openX = 0;

    if (_backgroundView != null) {
      _backgroundView.onUpdate(dc);
      openX = (width * DRAWER_STRIP_RATIO).toNumber();
      drawerX = width - ((width - openX) * _drawerProgress).toNumber();

      dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_DK_GRAY);
      dc.fillRectangle(drawerX - DRAWER_EDGE_WIDTH, 0, DRAWER_EDGE_WIDTH, height);
    }

    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
    dc.fillRectangle(drawerX, 0, width - drawerX, height);

    // Options are left-aligned against the drawer edge and slide in with it.
    var padding = (width * TEXT_LEFT_PADDING_RATIO).toNumber();
    var textX = drawerX + padding;
    // Fonts are chosen for the fully open drawer, so they don't change mid-slide.
    var openTextX = openX + padding;
    var rightMargin = (width * TEXT_RIGHT_MARGIN_RATIO).toNumber();
    var centerY = height / 2;
    var rowSpacing = (height * ROW_SPACING_RATIO).toNumber();

    var options = _options as Lang.Array;
    for (var i = 0; i < options.size(); i += 1) {
      var isSelected = (i == _selectedIndex);
      var text = options[i] as Lang.String;
      var rowCenterY = centerY + ((i - _selectedIndex) * rowSpacing);
      var font = _fitFont(dc, text, isSelected ? SELECTED_FONTS : UNSELECTED_FONTS, openTextX, rowCenterY, rightMargin);

      dc.setColor(isSelected ? Graphics.COLOR_BLACK : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
      dc.drawText(textX, rowCenterY, font, text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
  }

  // Returns the largest font in which text, starting at textX on the row centered
  // at rowCenterY, ends before the screen's right edge (minus rightMargin).
  function _fitFont(dc, text, fonts, textX, rowCenterY, rightMargin) {
    for (var i = 0; i < fonts.size(); i += 1) {
      var font = fonts[i];
      // On a round screen the row is narrowest at its edge farthest from the
      // screen center, so check the right edge there.
      var halfHeight = dc.getFontHeight(font) / 2;
      var farthestY = (rowCenterY < dc.getHeight() / 2) ? rowCenterY - halfHeight : rowCenterY + halfHeight;
      var maxWidth = _screenRightEdgeAt(dc, farthestY) - rightMargin - textX;
      if (dc.getTextWidthInPixels(text, font) <= maxWidth) {
        return font;
      }
    }
    return fonts[fonts.size() - 1];
  }

  // The x where the visible screen ends on row y (the full width on non-round screens).
  function _screenRightEdgeAt(dc, y) {
    var width = dc.getWidth();
    if (System.getDeviceSettings().screenShape != System.SCREEN_SHAPE_ROUND) {
      return width;
    }
    var radius = width / 2.0;
    var dy = y - (dc.getHeight() / 2.0);
    if (dy * dy >= radius * radius) {
      return radius;
    }
    return (radius + Math.sqrt((radius * radius) - (dy * dy))).toNumber();
  }

  // Input is ignored while the drawer is sliding, so a quick double press
  // can't select an option mid-animation or close the drawer twice.

  function handleDownPress() {
    var options = _options as Lang.Array;
    if (_isAnimating() || _selectedIndex >= options.size() - 1) {
      return;
    }
    _selectedIndex += 1;
    WatchUi.requestUpdate();
  }

  function handleUpPress() {
    if (_isAnimating() || _selectedIndex <= 0) {
      return;
    }
    _selectedIndex -= 1;
    WatchUi.requestUpdate();
  }

  function handleStartStopPress() {
    if (_isAnimating() || _onSelect == null) {
      return;
    }
    var options = _options as Lang.Array;
    _onSelect.invoke(_selectedIndex, options[_selectedIndex]);
  }

  function handleBackPress() {
    if (_onBack == null) {
      return false;
    }
    if (!_isAnimating()) {
      _onBack.invoke();
    }
    return true;
  }
}
