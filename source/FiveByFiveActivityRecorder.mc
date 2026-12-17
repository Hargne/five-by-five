using Toybox.Activity;
using Toybox.ActivityRecording;
using Toybox.FitContributor;
using Toybox.Lang;
using Toybox.Sensor;

// Records the workout as a Strength Training activity, so it syncs to Garmin
// Connect with its duration, heart rate and calories. Each warmup, rest and set
// is its own lap.
//
// Connect IQ apps can't write Garmin's own strength-training set data (exercise,
// reps, weight per set), so Connect shows laps rather than its exercise/set table.
// Instead, the weight lifted per exercise is added as custom summary fields.
class FiveByFiveActivityRecorder {
  // FIT field id of each exercise's weight in kg; the lb field is the id plus
  // LB_FIELD_ID_OFFSET. Must match resources/fitContributions/fitContributions.xml,
  // which gives each field its Garmin Connect label and unit.
  const FIELD_IDS = {
    "Squat" => 0,
    "Bench Press" => 1,
    "Barbell Row" => 2,
    "Overhead Press" => 3,
    "Deadlift" => 4
  };
  const LB_FIELD_ID_OFFSET = 10;

  var _session;
  // The weight field of each exercise in the workout being recorded, by exercise name.
  var _weightFields;

  function initialize() {
    _session = null;
    _weightFields = {};
  }

  function isRecording() {
    return _session != null;
  }

  // Starts a new recording, unless one is already running. exercises are the
  // workout's exercises; each gets a weight field in unit ("kg" or "lb").
  function start(workoutName, exercises, unit) {
    if (_session != null || !(Toybox has :ActivityRecording)) {
      return;
    }
    Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    _session = ActivityRecording.createSession({
      :name => "5x5 Workout " + workoutName,
      :sport => Activity.SPORT_TRAINING,
      :subSport => Activity.SUB_SPORT_STRENGTH_TRAINING
    });
    _createWeightFields(exercises, unit);
    _session.start();
  }

  function _createWeightFields(exercises, unit) {
    _weightFields = {};
    if (!(_session has :createField)) {
      return;
    }
    var unitOffset = "lb".equals(unit) ? LB_FIELD_ID_OFFSET : 0;
    var allExercises = exercises as Lang.Array;
    for (var i = 0; i < allExercises.size(); i += 1) {
      var exerciseName = (allExercises[i] as Lang.Dictionary)[:name] as Lang.String;
      var fieldId = FIELD_IDS[exerciseName];
      if (fieldId == null) {
        continue;
      }
      fieldId += unitOffset;
      _weightFields[exerciseName] = _session.createField(
        "weight_" + fieldId,
        fieldId,
        FitContributor.DATA_TYPE_FLOAT,
        { :mesgType => FitContributor.MESG_TYPE_SESSION, :units => unit }
      );
    }
  }

  // Sets the weight shown for an exercise on the Garmin Connect activity page.
  // An exercise that's never set (e.g. skipped) has no value there.
  function setExerciseWeight(exerciseName, weight) {
    var field = _weightFields[exerciseName];
    if (field != null) {
      (field as FitContributor.Field).setData(weight.toFloat());
    }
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
    _weightFields = {};
    Sensor.setEnabledSensors([]);
  }
}
