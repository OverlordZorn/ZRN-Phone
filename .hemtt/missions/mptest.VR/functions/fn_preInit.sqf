/*
* Author: Zorn
* preInit on every machine. The server makes the id of this round: the same for every machine, so the report can tell
* rounds in one RPT apart. Every machine records the events of ACE Phone that reach it.
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* call mptest_fnc_preInit;
*
* Public: No
*/

if ( isServer ) then {
    private _utc = systemTimeUTC apply { [str _x, "0" + str _x] select (_x < 10) };
    private _session = format ["S%1%2%3T%4%5%6", _utc select 0, _utc select 1, _utc select 2, _utc select 3, _utc select 4, _utc select 5];
    missionNamespace setVariable ["mptest_session", _session, true];
};

// API events, should only be raised on the server
mptest_ready = [];
mptest_called = [];
["zrn_phone_ready", { mptest_ready pushBack _this }] call CBA_fnc_addEventHandler;
["zrn_phone_called", { mptest_called pushBack _this }] call CBA_fnc_addEventHandler;

// Internal events, should only reach the clients concerned: missed call, ringing in a vehicle
mptest_missed = [];
mptest_ringUI = [];
["zrn_phone_missedCall", { mptest_missed pushBack (_this select [0, 2]) }] call CBA_fnc_addEventHandler;
["zrn_phone_playSound", { mptest_ringUI pushBack _this }] call CBA_fnc_addEventHandler;

// Ringing during a call has to start and stop on every machine
mptest_ringStarts = [];
mptest_ringStops = [];
["zrn_phone_startRinging", { mptest_ringStarts pushBack [_this select 0, _this select 1] }] call CBA_fnc_addEventHandler;
["zrn_phone_stopRinging", { mptest_ringStops pushBack (_this select 0) }] call CBA_fnc_addEventHandler;

// Ringtones this machine plays itself or gets from others [file, mission time], recorded by "ready" of the scenario
mptest_rings = [];

// Messages, delivery reports, power and reception only reach the holder of the phone, dial tones only who is close enough
mptest_messages = [];
mptest_delivered = [];
mptest_power = [];
mptest_dialTones = [];
["zrn_phone_message", { mptest_messages pushBack [_this select 0, (_this select 1) select 2, round (serverTime * 10) / 10] }] call CBA_fnc_addEventHandler;
["zrn_phone_messageDelivered", { mptest_delivered pushBack (_this select 0) }] call CBA_fnc_addEventHandler;
["zrn_phone_power", { mptest_power pushBack (_this select [0, 2]) }] call CBA_fnc_addEventHandler;
["ace_explosives_dialTone", { mptest_dialTones pushBack (_this select [0, 2]) }] call CBA_fnc_addEventHandler;

// API events for the server only
mptest_transmitting = [];
mptest_messaged = [];
["zrn_phone_transmitting", { mptest_transmitting pushBack _this }] call CBA_fnc_addEventHandler;
["zrn_phone_messaged", { mptest_messaged pushBack _this }] call CBA_fnc_addEventHandler;
mptest_soundIDs = false;

// Written by the silent voice system of description.ext
mptest_links = [];
mptest_serverLinks = [];
