/*
* Author: Zorn
* Writes a numbered line into the chat and the log, with the time since the last one. The numbers are the reference for feedback.
*
* Arguments:
* 0: Text <STRING>
*
* Return Value:
* None
*
* Example:
* ["Tor öffnet sich"] call pt_fnc_log;
*
* Public: No
*/

params ["_text"];

private _now = diag_tickTime;
pt_count = (missionNamespace getVariable ["pt_count", 0]) + 1;
private _passed = _now - (missionNamespace getVariable ["pt_last", _now]);
pt_last = _now;

private _line = format ["#%1 (+%2 s) %3", pt_count, _passed toFixed 1, _text];
systemChat _line;
["Z00", "INFO", _line] call mptest_fnc_log;
