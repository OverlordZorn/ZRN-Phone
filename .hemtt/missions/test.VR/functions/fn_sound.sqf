/*
* Author: Zorn
* Plays a sound of this mission, to compare it.
*
* Arguments:
* 0: Name of the file <STRING>
*
* Return Value:
* None
*
* Example:
* ["message_a"] call pt_fnc_sound;
*
* Public: No
*/

params ["_name"];

stopSound (missionNamespace getVariable ["pt_sound", -1]);
pt_sound = playSoundUI [getMissionPath format ["sounds\%1.wss", _name], 0.6];
[format ["Probe: %1", _name]] call pt_fnc_log;
