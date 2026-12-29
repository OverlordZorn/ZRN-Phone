/*
* Author: Zorn
* The tasks, texts are in stringtable.xml. Nothing here is checked by the game, the autotest already does that.
* Ids are one letter and two digits, and are the test ids of the log lines. Don't reuse an id for another test.
*
* Arguments:
* None
*
* Return Value:
* Tests <ARRAY>
*
* Example:
* call mptest_fnc_tests;
*
* Public: No
*/

#define YES_NO [["works", "STR_mptest_ui_works", "PASS"], ["broken", "STR_mptest_ui_broken", "FAIL"]]
#define TONES_FIT [["fits", "STR_mptest_ui_fits", "PASS"], ["early", "STR_mptest_ui_early", "FAIL"], ["late", "STR_mptest_ui_late", "FAIL"], ["missing", "STR_mptest_ui_missing", "FAIL"], ["ugly", "STR_mptest_ui_ugly", "FAIL"]]

private _fnc_test = {
    params ["_id", "_group", "_type", "_steps", "_more"];
    private _test = createHashMapFromArray [
        ["id", _id], ["group", _group], ["type", _type],
        ["title", format ["STR_mptest_%1_title", _id]],
        ["expected", format ["STR_mptest_%1_expected", _id]]
    ];
    private _keys = [];
    for "_i" from 1 to _steps do { _keys pushBack [format ["STR_mptest_%1_%2", _id, _i]] };
    _test set ["steps", _keys];
    _test merge [createHashMapFromArray _more, true];
    _test
};

[
    ["T40", "STR_mptest_group_clicks", "documents", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T40_fits", "PASS"], ["lost", "STR_mptest_T40_lost", "FAIL"], ["twice", "STR_mptest_T40_twice", "FAIL"]]],
        ["why", "STR_mptest_T40_why"]
    ]] call _fnc_test,

    ["T41", "STR_mptest_group_look", "whiteboard", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", YES_NO],
        ["why", "STR_mptest_T41_why"]
    ]] call _fnc_test,

    ["T42", "STR_mptest_group_tones", "listen", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["a", "STR_mptest_T42_a", "PASS"], ["b", "STR_mptest_T42_b", "PASS"], ["c", "STR_mptest_T42_c", "PASS"], ["none", "STR_mptest_T42_none", "FAIL"]]],
        ["why", "STR_mptest_T42_why"],
        ["links", [["STR_mptest_T42_link1", "[""message_a""] call pt_fnc_sound"], ["STR_mptest_T42_link2", "[""message_b""] call pt_fnc_sound"], ["STR_mptest_T42_link3", "[""message_c""] call pt_fnc_sound"], ["STR_mptest_T42_link4", "[""message""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T43", "STR_mptest_group_tones", "listen", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["a", "STR_mptest_T43_a", "PASS"], ["b", "STR_mptest_T43_b", "PASS"], ["c", "STR_mptest_T43_c", "PASS"], ["none", "STR_mptest_T43_none", "FAIL"]]],
        ["why", "STR_mptest_T43_why"],
        ["links", [["STR_mptest_T43_link1", "[""connected_a""] call pt_fnc_sound"], ["STR_mptest_T43_link2", "[""connected_b""] call pt_fnc_sound"], ["STR_mptest_T43_link3", "[""connected_c""] call pt_fnc_sound"]]]
    ]] call _fnc_test,

    ["T44", "STR_mptest_group_tones", "listen", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["a", "STR_mptest_T44_a", "PASS"], ["b", "STR_mptest_T44_b", "PASS"], ["c", "STR_mptest_T44_c", "PASS"], ["none", "STR_mptest_T44_none", "FAIL"]]],
        ["why", "STR_mptest_T44_why"],
        ["links", [["STR_mptest_T44_link1", "[""key_function_a""] call pt_fnc_sound"], ["STR_mptest_T44_link2", "[""key_function_b""] call pt_fnc_sound"], ["STR_mptest_T44_link3", "[""key_function_c""] call pt_fnc_sound"]]]
    ]] call _fnc_test,

    ["T45", "STR_mptest_group_tones", "talk", 1, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T45_fits", "PASS"], ["long", "STR_mptest_T45_long", "FAIL"], ["short", "STR_mptest_T45_short", "FAIL"]]],
        ["why", "STR_mptest_T45_why"]
    ]] call _fnc_test,

    ["T46", "STR_mptest_group_tones", "listen", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T46_fits", "PASS"], ["long", "STR_mptest_T46_long", "FAIL"], ["short", "STR_mptest_T46_short", "FAIL"]]],
        ["links", [["STR_mptest_T46_link1", "[""call""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T48", "STR_mptest_group_look", "whiteboard", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["both", "STR_mptest_T48_both", "PASS"], ["one", "STR_mptest_T48_one", "PASS"], ["bad", "STR_mptest_T48_bad", "FAIL"]]],
        ["why", "STR_mptest_T48_why"]
    ]] call _fnc_test,

    ["T49", "STR_mptest_group_look", "whiteboard", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T49_fits", "PASS"], ["slow", "STR_mptest_T49_slow", "FAIL"], ["fast", "STR_mptest_T49_fast", "FAIL"], ["bad", "STR_mptest_T49_bad", "FAIL"]]],
        ["why", "STR_mptest_T49_why"]
    ]] call _fnc_test,

    ["T50", "STR_mptest_group_look", "whiteboard", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T50_fits", "PASS"], ["labels", "STR_mptest_T50_labels", "FAIL"], ["keys", "STR_mptest_T50_keys", "FAIL"]]],
        ["why", "STR_mptest_T50_why"]
    ]] call _fnc_test,

    ["T51", "STR_mptest_group_look", "documents", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T51_fits", "PASS"], ["slow", "STR_mptest_T51_slow", "FAIL"], ["fast", "STR_mptest_T51_fast", "FAIL"], ["bad", "STR_mptest_T51_bad", "FAIL"]]],
        ["why", "STR_mptest_T51_why"],
        ["links", [["STR_mptest_T51_link1", "[""message""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T52", "STR_mptest_group_look", "listen", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T52_fits", "PASS"], ["long", "STR_mptest_T52_long", "FAIL"], ["short", "STR_mptest_T52_short", "FAIL"]]],
        ["why", "STR_mptest_T52_why"]
    ]] call _fnc_test,

    ["T53", "STR_mptest_group_tones", "listen", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T53_fits", "PASS"], ["loud", "STR_mptest_T53_loud", "FAIL"], ["quiet", "STR_mptest_T53_quiet", "FAIL"], ["long", "STR_mptest_T53_long", "FAIL"], ["bad", "STR_mptest_T53_bad", "FAIL"]]],
        ["why", "STR_mptest_T53_why"],
        ["links", [["STR_mptest_T53_link1", "[""ied""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T54", "STR_mptest_group_look", "whiteboard", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T54_fits", "PASS"], ["slow", "STR_mptest_T54_slow", "FAIL"], ["fast", "STR_mptest_T54_fast", "FAIL"], ["small", "STR_mptest_T54_small", "FAIL"], ["bad", "STR_mptest_T54_bad", "FAIL"]]],
        ["why", "STR_mptest_T54_why"],
        ["links", [["STR_mptest_T54_link1", "[""call""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T55", "STR_mptest_group_tones", "listen", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T55_fits", "PASS"], ["short", "STR_mptest_T55_short", "FAIL"], ["long", "STR_mptest_T55_long", "FAIL"], ["bad", "STR_mptest_T55_bad", "FAIL"]]],
        ["why", "STR_mptest_T55_why"]
    ]] call _fnc_test,

    ["T57", "STR_mptest_group_look", "whiteboard", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T57_fits", "PASS"], ["bad", "STR_mptest_T57_bad", "FAIL"]]],
        ["why", "STR_mptest_T57_why"]
    ]] call _fnc_test,

    ["T56", "STR_mptest_group_contacts", "whiteboard", 3, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", [["fits", "STR_mptest_T56_fits", "PASS"], ["bad", "STR_mptest_T56_bad", "FAIL"]]],
        ["why", "STR_mptest_T56_why"],
        ["links", [["STR_mptest_T56_link1", "[""ied""] spawn pt_fnc_event"]]]
    ]] call _fnc_test,

    ["T47", "STR_mptest_group_look", "whiteboard", 2, [
        ["question", "STR_mptest_ui_ask"],
        ["answers", YES_NO]
    ]] call _fnc_test
]
