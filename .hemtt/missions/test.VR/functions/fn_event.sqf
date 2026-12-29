/*
* Author: Zorn
* Something that happens to the phone of the player.
*
* Arguments:
* 0: "call", "callShort", "message", "long", "three" or "ied" <STRING>
* 1: Delay in seconds <NUMBER> (default: 8)
*
* Return Value:
* None
*
* Example:
* ["call", 8] spawn pt_fnc_event;
*
* Public: No
*/

params ["_event", ["_delay", 8]];

if (!canSuspend) exitWith {};

if (missionNamespace getVariable ["pt_busy", false]) exitWith {
    systemChat "Es läuft noch etwas, bitte kurz warten.";
};
pt_busy = true;

openMap false;
[format ["Geht in %1 s los", _delay]] call pt_fnc_log;
uiSleep _delay;

private _number = [player] call zrn_phone_fnc_getNumber;
private _annas = "5550200";

switch (_event) do {
    case "call";
    case "callShort": {
        private _phone = ((items pt_anna) select {_x in zrn_phone_deviceNumbers}) param [0, ""];
        ["Anna wählt deine Nummer"] call pt_fnc_log;
        ["zrn_phone_dial", [pt_anna, _phone, _number]] call CBA_fnc_serverEvent;

        if (_event == "callShort") then {
            uiSleep 2.5;
            ["Anna legt auf"] call pt_fnc_log;
            ["zrn_phone_hangUp", [pt_anna]] call CBA_fnc_serverEvent;
        };
    };
    case "message": {
        [player, "Hallo, hier ist Anna. Wo bist du gerade?", _annas] call zrn_phone_fnc_sendMessage;
    };
    case "long": {
        [player, "Lagebericht: Der Konvoi ist um 14:30 Uhr am nördlichen Übergang aufgebrochen und erreicht die Brücke voraussichtlich in zwanzig Minuten. Bitte sichert die Straße und meldet euch, sobald ihr in Stellung seid. Das Tor könnt ihr mit 555 0101 öffnen. Rückfragen an die Zentrale.", "555 0100"] call zrn_phone_fnc_sendMessage;
    };
    case "ied": {
        private _ied = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, 50, 0]);
        [player, _ied, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED;
        ["Sprengsatz liegt 50 m vor dir"] call pt_fnc_log;
    };
    case "three": {
        {
            [player, _x, _annas] call zrn_phone_fnc_sendMessage;
            uiSleep 3;
        } forEach ["Erste Nachricht", "Zweite Nachricht", "Dritte Nachricht"];
    };
};

// Let all sounds end first
uiSleep 8;
pt_busy = false;
