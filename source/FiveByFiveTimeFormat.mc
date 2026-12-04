using Toybox.Lang;

module FiveByFiveTimeFormat {
  // Formats a duration in milliseconds as "mm:ss".
  function formatElapsed(elapsedMs) as Lang.String {
    var elapsedSeconds = elapsedMs / 1000;
    var minutes = elapsedSeconds / 60;
    var seconds = elapsedSeconds % 60;
    return minutes.format("%02d") + ":" + seconds.format("%02d");
  }
}
