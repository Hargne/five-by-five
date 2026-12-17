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

// Easy adds one plate increment (2.5 kg for Squat) to every workout containing the exercise.
(:test)
function testProgressExerciseAddsIncrement(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 50.0);

    manager.progressExercise("Squat");

    var squatInB = findExerciseByName(manager.getWorkoutByName("B"), "Squat");
    Test.assertMessage(squatInB[:weight] == 52.5, "Expected 52.5 kg, got " + squatInB[:weight]);
    return true;
}

// Two failures keep the weight; the third in a row deloads by 10%, rounded to the
// nearest increment (102.5 * 0.9 = 92.25 -> 92.5), and resets the count.
(:test)
function testThirdFailureInARowDeloads(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 102.5);
    var squat = findExerciseByName(manager.getWorkoutByName("A"), "Squat");

    Test.assertMessage(!manager.failExercise("Squat"), "First failure should not deload");
    Test.assertMessage(!manager.failExercise("Squat"), "Second failure should not deload");
    Test.assertMessage(squat[:weight] == 102.5, "Expected weight kept at 102.5 kg, got " + squat[:weight]);

    Test.assertMessage(manager.failExercise("Squat"), "Third failure should deload");
    Test.assertMessage(squat[:weight] == 92.5, "Expected deload to 92.5 kg, got " + squat[:weight]);
    Test.assertMessage(manager.getFailureCount("Squat") == 0, "Expected failure count reset after deload");
    return true;
}

// Hard adds half an increment (1.25 kg for Squat) and, as a completed workout,
// breaks the failure streak.
(:test)
function testHardAddsHalfIncrementAndResetsFailureStreak(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 60.0);

    manager.failExercise("Squat");
    manager.failExercise("Squat");
    manager.progressExerciseSlowly("Squat");

    var squat = findExerciseByName(manager.getWorkoutByName("A"), "Squat");
    Test.assertMessage(squat[:weight] == 61.25, "Expected 61.25 kg, got " + squat[:weight]);
    Test.assertMessage(manager.getFailureCount("Squat") == 0, "Expected Hard to reset the failure count");
    Test.assertMessage(!manager.failExercise("Squat"), "A failure after Hard should not deload");
    return true;
}

(:test)
function testFormatWeightQuarterKilo(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");

    var text = manager.formatWeight(61.25);

    Test.assertMessage(text.equals("61.25 kg"), "Expected '61.25 kg', got '" + text + "'");
    return true;
}

// A deload never goes below the empty bar (22.5 * 0.9 = 20.25 -> 20, and 20 stays 20).
(:test)
function testDeloadNeverGoesBelowEmptyBar(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Overhead Press", 20.0);

    var deloaded = manager.getDeloadWeight("Overhead Press");

    Test.assertMessage(deloaded == 20.0, "Expected the 20 kg bar as the floor, got " + deloaded);
    return true;
}

// Discarding a workout undoes the progressions and failures recorded during it.
(:test)
function testDiscardWorkoutRestoresWeightsAndFailures(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 50.0);
    manager.editExerciseWeight("Bench Press", 40.0);
    manager.selectWorkout("A");

    manager.beginWorkout();
    manager.progressExercise("Squat");
    manager.failExercise("Bench Press");
    manager.discardWorkout();

    var squatInB = findExerciseByName(manager.getWorkoutByName("B"), "Squat");
    Test.assertMessage(squatInB[:weight] == 50.0, "Expected Squat back at 50.0 kg, got " + squatInB[:weight]);
    Test.assertMessage(manager.getFailureCount("Bench Press") == 0, "Expected Bench Press failure discarded");
    Test.assertMessage(!manager.isWorkoutInProgress(), "Expected no workout in progress after discard");
    return true;
}

// Saving keeps the workout's changes and selects the other workout for next time.
(:test)
function testSaveWorkoutKeepsChangesAndSelectsOtherWorkout(logger as Test.Logger) as Lang.Boolean {
    var manager = new FiveByFiveWorkoutManager();
    manager.setUnit("kg");
    manager.editExerciseWeight("Squat", 50.0);
    manager.selectWorkout("A");

    manager.beginWorkout();
    manager.recordExerciseResult("Squat", "easy");
    manager.progressExercise("Squat");
    manager.saveWorkout(1800000);

    var squat = findExerciseByName(manager.getWorkoutByName("A"), "Squat");
    Test.assertMessage(squat[:weight] == 52.5, "Expected Squat kept at 52.5 kg, got " + squat[:weight]);
    Test.assertMessage(manager.getCurrentWorkout()[:name].equals("B"), "Expected workout B selected next");
    var history = manager.getHistory();
    var lastEntry = history[history.size() - 1];
    Test.assertMessage(lastEntry["workout"].equals("A"), "Expected history entry for workout A");
    Test.assertMessage(lastEntry["exercises"][0]["weight"] == 50.0, "Expected history to record the weight lifted (50.0 kg)");
    return true;
}
