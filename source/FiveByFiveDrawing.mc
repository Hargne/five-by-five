using Toybox.Lang;

module FiveByFiveDrawing {
  // Returns the first (largest) font in fonts in which text fits within maxWidth,
  // or the last (smallest) font if none does.
  function fitFont(dc, text, maxWidth, fonts as Lang.Array) {
    for (var i = 0; i < fonts.size(); i += 1) {
      if (dc.getTextWidthInPixels(text, fonts[i]) <= maxWidth) {
        return fonts[i];
      }
    }
    return fonts[fonts.size() - 1];
  }
}
