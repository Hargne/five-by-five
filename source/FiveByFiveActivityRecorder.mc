using Toybox.Activity;
using Toybox.ActivityRecording;
using Toybox.Lang;
using Toybox.Sensor;

// Records the workout as a Strength Training activity, so it syncs to Garmin
// Connect with its duration, heart rate and calories. Each warmup, rest and set
// is its own lap.
//
// Connect IQ apps can't write Garmin's own strength-training set data (exercise,
// reps, weight per set), so Connect shows laps rather than its exercise/set table.
class FiveByFiveActivityRecorder {
  var _session;

  function initialize() {
    _session = null;
  }

  function isRecording() {
    return _session != null;
  }

  // Starts a new recording, unless one is already running.
  function start(workoutName) {
    if (_session != null || !(Toybox has :ActivityRecording)) {
      return;
    }
    Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    _session = ActivityRecording.createSession({
      :name => "5x5 Workout " + workoutName,
      :sport => Activity.SPORT_TRAINING,
      :subSport => Activity.SUB_SPORT_STRENGTH_TRAINING
    });
    _session.start();
  }

  // Ends the current lap and starts the next one.
  function addLap() {
    if (_session != null && _session.isRecording()) {
      _session.addLap();
    }
  }

  // Stops the timer, e.g. when the workout is complete but not yet saved, so
  // time spent deciding whether to save isn't recorded.
  function stop() {
    if (_session != null && _session.isRecording()) {
      _session.stop();
    }
  }

  // Stops and saves the activity; it syncs to Garmin Connect like any other.
  function save() {
    if (_session == null) {
      return;
    }
    stop();
    _session.save();
    _finish();
  }

  // Stops and throws away the activity.
  function discard() {
    if (_session == null) {
      return;
    }
    stop();
    _session.discard();
    _finish();
  }

  function _finish() {
    _session = null;
    Sensor.setEnabledSensors([]);
  }
}
