/*
* Author: Zorn
* The tests: the one source for the player tasks, the checklist and the report. Texts are in stringtable.xml.
* - E01 and P..: checked by the unattended round (fn_scenario.sqf), P.. are no tasks for players,
* - H..: only people can judge these, tasks for a round with real players.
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

#define GETTING_STARTED "STR_mptest_group_start"
#define SOUNDS "STR_mptest_group_sounds"
#define HANDLING "STR_mptest_group_handling"
#define YES_NO [["works", "STR_mptest_ui_works", "PASS"], ["broken", "STR_mptest_ui_broken", "FAIL"]]
#define IS_OPEN (!isNull (uiNamespace getVariable ["zrn_phone_display", displayNull]))

private _fnc_test = {
    params ["_id", "_group", "_type", "_steps", ["_more", []]];
    private _test = createHashMapFromArray [
        ["id", _id], ["group", _group], ["type", _type], ["steps", _steps],
        ["title", format ["STR_mptest_%1_title", _id]],
        ["why", format ["STR_mptest_%1_why", _id]],
        ["who", format ["STR_mptest_%1_who", _id]],
        ["expected", format ["STR_mptest_%1_expected", _id]]
    ];
    _test merge [createHashMapFromArray _more, true];
    _test
};

private _tests = [
    ["E01", GETTING_STARTED, "wait", [
        ["STR_mptest_E01_1", "client", { missionNamespace getVariable ["mptest_checksDone", false] }]
    ]] call _fnc_test,

    // ringing nearby at volumes 1 to 5
    ["H01", SOUNDS, "listen", [
        ["STR_mptest_H01_1"],
        ["STR_mptest_H01_2"],
        ["STR_mptest_H01_3"],
        ["STR_mptest_H01_4"]
    ], [
        ["question", "STR_mptest_H01_question"],
        ["answers", [
            ["louder", "STR_mptest_H01_louder", "PASS"],
            ["same", "STR_mptest_H01_same", "FAIL"],
            ["some", "STR_mptest_H01_some", "FAIL"],
            ["nothing", "STR_mptest_H01_nothing", "FAIL"]
        ]]
    ]] call _fnc_test,

    // ringing in a vehicle
    ["H02", SOUNDS, "car", [
        ["STR_mptest_H02_1", "client", { !isNil "mptest_car" && { objectParent player isEqualTo mptest_car } && { { isPlayer _x } count crew mptest_car >= 2 } }],
        ["STR_mptest_H02_2"],
        ["STR_mptest_H02_3"]
    ], [
        ["reports", 2],
        ["question", "STR_mptest_H02_question"],
        ["answers", [
            ["all", "STR_mptest_H02_all", "PASS"],
            ["behind", "STR_mptest_H02_behind", "FAIL"],
            ["some", "STR_mptest_H02_some", "FAIL"],
            ["nothing", "STR_mptest_H02_nothing", "FAIL"]
        ]],
        ["target", { missionNamespace getVariable ["mptest_car", objNull] }]
    ]] call _fnc_test,

    // vibration only for the holder
    ["H03", SOUNDS, "listen", [
        ["STR_mptest_H03_1"],
        ["STR_mptest_H03_2"]
    ], [
        ["reports", 2],
        ["question", "STR_mptest_H03_question"],
        ["answers", [
            ["holder", "STR_mptest_H03_holder", "PASS"],
            ["both", "STR_mptest_H03_both", "FAIL"],
            ["nobody", "STR_mptest_H03_nobody", "FAIL"]
        ]]
    ]] call _fnc_test,

    // real mouse clicks, also fast double clicks
    ["H04", HANDLING, "interact", [
        ["STR_mptest_H04_1", "client", { IS_OPEN }],
        ["STR_mptest_H04_2", "client", { IS_OPEN && { zrn_phone_input isEqualTo "5550100" } }],
        ["STR_mptest_H04_3"],
        ["STR_mptest_H04_4"]
    ], [
        ["question", "STR_mptest_H04_question"],
        ["answers", [
            ["works", "STR_mptest_H04_all", "PASS"],
            ["missing", "STR_mptest_H04_missing", "FAIL"],
            ["twice", "STR_mptest_H04_twice", "FAIL"],
            ["wrong", "STR_mptest_H04_wrong", "FAIL"]
        ]]
    ]] call _fnc_test,

    // German texts fit the screen
    ["H05", HANDLING, "documents", [
        ["STR_mptest_H05_1"],
        ["STR_mptest_H05_2"],
        ["STR_mptest_H05_3"]
    ], [
        ["question", "STR_mptest_H05_question"],
        ["answers", YES_NO]
    ]] call _fnc_test,

    // the key for handheld devices
    ["H06", HANDLING, "interact", [
        ["STR_mptest_H06_1", "client", { IS_OPEN }],
        ["STR_mptest_H06_2", "client", { !IS_OPEN }],
        ["STR_mptest_H06_3"]
    ], [
        ["question", "STR_mptest_H06_question"],
        ["answers", YES_NO]
    ]] call _fnc_test
];

// decided by the unattended round alone
_tests append ((["P01", "P02", "P03", "P04", "P05", "P06", "P07", "P08", "P09", "P10", "P11", "P12"]) apply {
    createHashMapFromArray [
        ["id", _x], ["task", false], ["group", GETTING_STARTED], ["steps", []],
        ["title", format ["STR_mptest_%1_title", _x]],
        ["expected", "STR_mptest_auto_expected"]
    ]
});

_tests
