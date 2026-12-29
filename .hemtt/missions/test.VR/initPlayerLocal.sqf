params ["_player"];

_player allowDamage false;
_player addItem "ZRN_Phone";

[] spawn mptest_fnc_taskClient;
[] spawn pt_fnc_timeline;

// Contacts of the mission, once the phone has its number
[] spawn {
    waitUntil {uiSleep 0.5; ([player] call zrn_phone_fnc_getNumber) != ""};

    {
        [player, _x select 0, _x select 1] call zrn_phone_fnc_addContact;
    } forEach [["Anna", "555 0200"], ["Zentrale", "555 0100"], ["Tor", "555 0101"], ["Immer besetzt", "555 0102"]];

    [format ["Dein Telefon ist bereit, Nummer %1", [player] call zrn_phone_fnc_getNumber]] call pt_fnc_log;
};

// The delay is long enough to open or close the phone first
{
    _x params ["_event", "_title"];

    _player addAction [format ["<t color='#e0a030'>%1</t>", _title], {
        [_this select 3, 8] spawn pt_fnc_event;
    }, _event, 1.5 - 0.1 * _forEachIndex, false];
} forEach [
    ["call", "Anna ruft an (in 8 s)"],
    ["callShort", "Anna ruft an und legt gleich wieder auf (in 8 s)"],
    ["message", "Anna schreibt (in 8 s)"],
    ["long", "Zentrale schickt einen langen Text (in 8 s)"],
    ["three", "Drei Nachrichten nacheinander (in 8 s)"]
];
