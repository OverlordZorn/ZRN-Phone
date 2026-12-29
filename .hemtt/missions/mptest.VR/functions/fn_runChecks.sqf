/*
* Author: Zorn
* The checks every machine can do alone, at the start (scheduled). A line "<check> | <value>" per check:
* the report compares the line "versions" of all machines and reports a difference as a conflict.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn mptest_fnc_runChecks;
*
* Public: No
*/

if ( !canSuspend ) exitWith {};

// the session id comes from the server, the unit a moment after the mission start
waitUntil { uiSleep 0.5; !isNil "mptest_session" && { !hasInterface || { !isNull player } } };
uiSleep 2;

private _versions = ["cba_main", "ace_main", "ace_explosives", "zrn_phone"] apply {
    format ["%1 %2", _x, ["missing", getText (configFile >> "CfgPatches" >> _x >> "versionStr")] select (isClass (configFile >> "CfgPatches" >> _x))]
};
["E01", ["FAIL", "PASS"] select (isClass (configFile >> "CfgPatches" >> "zrn_phone")), format ["versions | %1", _versions joinString ", "]] call mptest_fnc_log;

// the scenario compares personal numbers
private _mode = missionNamespace getVariable ["zrn_phone_numberMode", -1];
["E01", ["FAIL", "PASS"] select (_mode isEqualTo 0), format ["personal numbers | mode %1", _mode]] call mptest_fnc_log;

private _objects = [missionNamespace getVariable ["mptest_ai", objNull], missionNamespace getVariable ["mptest_car", objNull]];
["E01", ["FAIL", "PASS"] select (_objects findIf { isNull _x } == -1), format ["objects exist | %1", _objects]] call mptest_fnc_log;

mptest_checksDone = true;
