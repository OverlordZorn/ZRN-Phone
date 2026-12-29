/*
* Author: Zorn
* Writes what the phone does into the chat and the log: display, tones, ringing, messages.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn pt_fnc_timeline;
*
* Public: No
*/

pt_fnc_alert = {["lautlos", "Vibration", "kurzer Ton"] select (((zrn_phone_alertSettings select 1) min 1) + 1)};

["zrn_phone_startRinging", {
    pt_ringing = true;
    ["Dein Telefon klingelt"] call pt_fnc_log;
}] call CBA_fnc_addEventHandler;
["zrn_phone_incomingCall", {
    if ((zrn_phone_alertSettings select 1) < 1) then {
        pt_ringing = (zrn_phone_alertSettings select 1) == 0;
        [["Anruf, Telefon ist lautlos", "Anruf, Telefon vibriert"] select (zrn_phone_alertSettings select 1 == 0)] call pt_fnc_log;
    };
}] call CBA_fnc_addEventHandler;
["zrn_phone_stopRinging", {
    params ["_device"];

    if (_device in zrn_phone_carried && {missionNamespace getVariable ["pt_ringing", false]}) then {
        pt_ringing = false;
        ["Klingeln endet"] call pt_fnc_log;
    };
}] call CBA_fnc_addEventHandler;
["zrn_phone_missedCall", {[format ["Verpasster Anruf, nach 1 s: %1", call pt_fnc_alert]] call pt_fnc_log}] call CBA_fnc_addEventHandler;
["zrn_phone_message", {
    params ["_device", "_message"];

    if (_device in zrn_phone_carried) then {
        [["Gesendete Nachricht gespeichert", format ["Nachricht angekommen: %1", call pt_fnc_alert]] select ((_message select 4) == 2)] call pt_fnc_log;
    };
}] call CBA_fnc_addEventHandler;

// Real mouse events on the keys, only for the log
pt_fnc_mouse = {["Z01", "INFO", format ["%1 | control %2, frame %3, state %4", _this select 0, _this select 1, diag_frameNo, zrn_phone_mouse]] call mptest_fnc_log};
// Changes of the display and tones of a call
private _state = "";
private _sound = -1;

while {true} do {
    private _isOpen = !isNull (uiNamespace getVariable ["zrn_phone_display", displayNull]);
    private _newState = ["closed", zrn_phone_state] select _isOpen;

    if (_newState != _state) then {
        private _old = _state;
        _state = _newState;

        if (_old in ["", "closed"] && {_isOpen}) then {
            private _display = uiNamespace getVariable ["zrn_phone_display", displayNull];
            {
                private _ctrl = _display displayCtrl (100 + _x);
                _ctrl ctrlAddEventHandler ["MouseButtonDown", {["down", ctrlIDC (_this select 0)] call pt_fnc_mouse}];
                _ctrl ctrlAddEventHandler ["MouseButtonDblClick", {["double", ctrlIDC (_this select 0)] call pt_fnc_mouse}];
                _ctrl ctrlAddEventHandler ["MouseButtonUp", {["up", ctrlIDC (_this select 0)] call pt_fnc_mouse}];
            } forEach [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17];
        };

        private _text = switch (true) do {
            case (_state == "calling"): {format ["Du rufst %1 an", zrn_phone_input]};
            case (_state == "result" && {_old == "calling"}): {format ["Anruf zu Ende, Anzeige und Ton: %1", zrn_phone_result]};
            case (_state == "result"): {format ["Anzeige: %1", zrn_phone_result]};
            case (_state == "sending"): {"Nachricht wird gesendet"};
            case (_state == "closed" && {_old != ""}): {"Telefon zu"};
            case (_old == "closed"): {"Telefon auf"};
            case (_old == "calling"): {"Du hast aufgelegt"};
            default {""};
        };

        if (_text != "") then {
            [_text] call pt_fnc_log;
        };
    };

    if (_state == "calling" && {zrn_phone_sound != _sound}) then {
        ["Ton: tuut"] call pt_fnc_log;
    };

    _sound = zrn_phone_sound;
    uiSleep 0.02;
};
