using Toybox.Test;
using Toybox.Lang;

(:test)
function testGetSteppedValueIncrementsIntegerPart(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 20.0, null, null);
    view.minValue = 0;
    view.maxValue = 999;

    var stepped = view.getSteppedValue(1);

    Test.assertMessage(stepped == 21.0, "Expected 21.0, got " + stepped);
    return true;
}

(:test)
function testGetSteppedValueDecrementsIntegerPart(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 20.0, null, null);
    view.minValue = 0;
    view.maxValue = 999;

    var stepped = view.getSteppedValue(-1);

    Test.assertMessage(stepped == 19.0, "Expected 19.0, got " + stepped);
    return true;
}

(:test)
function testGetSteppedValueReturnsNullBelowMinValue(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 0.0, null, null);
    view.minValue = 0;
    view.maxValue = 999;

    var stepped = view.getSteppedValue(-1);

    Test.assertMessage(stepped == null, "Expected null when stepping below minValue");
    return true;
}

(:test)
function testGetSteppedValueReturnsNullAboveMaxValue(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 999.0, null, null);
    view.minValue = 0;
    view.maxValue = 999;

    var stepped = view.getSteppedValue(1);

    Test.assertMessage(stepped == null, "Expected null when stepping above maxValue");
    return true;
}

// With the decimal part being edited, stepping should change only the decimal
// digit (20.5 -> 20.6) and leave the integer part untouched.
(:test)
function testGetSteppedValueStepsDecimalPartWithoutCarrying(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 20.5, null, null);
    view.minValue = 0;
    view.maxValue = 999;
    view._currentlyEditingPartIndex = 1;

    var stepped = view.getSteppedValue(1);

    Test.assertMessage(stepped != null, "Expected a stepped value, got null");
    Test.assertMessage((stepped - 20.6).abs() < 0.0001, "Expected ~20.6, got " + stepped);
    return true;
}

// Stepping the decimal digit past 9 should not carry into the integer part;
// it should be rejected (null) instead.
(:test)
function testGetSteppedValueDecimalPartStopsAtDigitBoundary(logger as Test.Logger) as Lang.Boolean {
    var view = new InputViewTemplate("Test", FiveByFiveInputType.NUMERIC, 20.9, null, null);
    view.minValue = 0;
    view.maxValue = 999;
    view._currentlyEditingPartIndex = 1;

    var stepped = view.getSteppedValue(1);

    Test.assertMessage(stepped == null, "Expected null when the decimal digit would exceed 9");
    return true;
}
