using Toybox.Test;
using Toybox.Lang;

function findExerciseByName(workout, exerciseName) {
    var exercises = workout[:exercises] as Lang.Array;
    for (var i = 0; i < exercises.size(); i += 1) {
        var exercise = exercises[i] as Lang.Dictionary;
        if (exercise[:name].equals(exerciseName)) {
            return exercise;
        }
    }
    return null;
}

(:test)
function testFormatWeightWholeNumber(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");

    var text = manager.formatWeight(20.0);

    Test.assertMessage(text.equals("20 kg"), "Expected '20 kg', got '" + text + "'");
    return true;
}

(:test)
function testFormatWeightDecimal(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");

    var text = manager.formatWeight(22.5);

    Test.assertMessage(text.equals("22.5 kg"), "Expected '22.5 kg', got '" + text + "'");
    return true;
}

// 20 kg at a 2.5 kg increment converts to 45 lb at a 5 lb increment
// (20 * 2.20462 = 44.0924, rounded to the nearest 5 lb increment).
(:test)
function testSetUnitConvertsWeightAndIncrementToLb(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 20.0);

    manager.setUnit("lb");

    var squat = findExerciseByName(manager.getWorkoutByName("A"), "Squat");
    Test.assertMessage(squat[:weight] == 45.0, "Expected 45.0 lb, got " + squat[:weight]);
    Test.assertMessage(squat[:increment] == 5.0, "Expected 5.0 lb increment, got " + squat[:increment]);
    Test.assertMessage(manager.getExerciseWeight(squat).equals("45 lb"), "Expected '45 lb', got '" + manager.getExerciseWeight(squat) + "'");
    return true;
}

// Converting kg -> lb -> kg round-trips exactly for values that land on a whole
// increment in both units, since the lb increment is exactly double the kg one.
(:test)
function testSetUnitRoundTripsBackToOriginalKgValue(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 20.0);

    manager.setUnit("lb");
    manager.setUnit("kg");

    var squat = findExerciseByName(manager.getWorkoutByName("A"), "Squat");
    Test.assertMessage(squat[:weight] == 20.0, "Expected round-trip weight of 20.0 kg, got " + squat[:weight]);
    Test.assertMessage(squat[:increment] == 2.5, "Expected round-trip increment of 2.5 kg, got " + squat[:increment]);
    return true;
}

// Squat appears in both workout A and workout B; editing it should update every
// workout that contains it, not just the currently selected one.
(:test)
function testEditExerciseWeightUpdatesAllWorkoutsContainingExercise(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");

    manager.editExerciseWeight("Squat", 42.5);

    var squatInA = findExerciseByName(manager.getWorkoutByName("A"), "Squat");
    var squatInB = findExerciseByName(manager.getWorkoutByName("B"), "Squat");
    Test.assertMessage(squatInA[:weight] == 42.5, "Expected workout A Squat weight to be updated");
    Test.assertMessage(squatInB[:weight] == 42.5, "Expected workout B Squat weight to be updated");
    return true;
}

(:test)
function testGetWorkoutByNameReturnsNullForUnknownName(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();

    var workout = manager.getWorkoutByName("C");

    Test.assertMessage(workout == null, "Expected null for an unknown workout name");
    return true;
}

(:test)
function testExercisesToStringJoinsNamesWithCommas(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    var exercises = [
        { :name => "Squat" },
        { :name => "Bench Press" },
        { :name => "Barbell Row" }
    ];

    var result = manager.exercisesToString(exercises);

    Test.assertMessage(
        result.equals("Squat, Bench Press, Barbell Row"),
        "Expected 'Squat, Bench Press, Barbell Row', got '" + result + "'"
    );
    return true;
}
