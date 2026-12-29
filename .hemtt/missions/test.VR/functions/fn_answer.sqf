/*
* Author: Zorn
* Anna and the headquarters answer messages of the player after a few seconds.
*
* Arguments:
* 0: Unit <OBJECT>
* 1: Number of the sender <STRING>
* 2: Number of the recipient <STRING>
* 3: Text <STRING>
*
* Return Value:
* None
*
* Example:
* [player, "12345678", "5550200", "Hallo"] call pt_fnc_answer;
*
* Public: No
*/

params ["", "_sender", "_number", "_text"];

private _answer = switch (_number) do {
    case "5550200": {format ["Du hast geschrieben: %1", _text]};
    case "5550100": {format ["Zentrale hat %1 Zeichen erhalten.", count toArray _text]};
    default {""};
};

if (_answer == "") exitWith {};

[{
    params ["_sender", "_answer", "_number"];

    [_sender, _answer, _number] call zrn_phone_fnc_sendMessage;
}, [_sender, _answer, _number], 5] call CBA_fnc_waitAndExecute;
