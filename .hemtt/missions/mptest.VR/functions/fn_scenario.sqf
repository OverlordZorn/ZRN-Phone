/*
* Author: Zorn
* The unattended scenario with two clients (dedicated server, scheduled). Runs only with a file scenario.txt in the
* mission (tools\mptest-local.ps1). The server leads:
* - "START client1" / "START client2" and "DONE" in its RPT tell the runner what to do; "STOP client2" lets a client leave
*   on purpose,
* - _fnc_ask lets a client do one step (mptest_fnc_scenarioClient) and waits for the answer, always with a time limit,
* - results go to the log under the ids of the tests, starting with "2P". Every check needs its own name: the report only
*   counts the latest result of a name.
* Keep the order: empty server, client 1, change something, client 2 joins late. The third step finds the JIP bugs.
*
* Both clients have the same Steam account, so the same UID, and ACE Phone gives every UID one personal phone:
* - client 2 gets a number from the mission before its first phone, otherwise it would get the phone of client 1,
* - the phone that changes hands is the second one of client 1, never the personal one: that would count as the personal
*   phone of client 2 as well.
*
* Words from tools\mptest-local.ps1 -Options leave parts out: skipVehicle, skipExplosive, skipRespawn
*
* Arguments:
* None
*
* Return Value:
* None
*
* Example:
* [] spawn mptest_fnc_scenario;
*
* Public: No
*/

// seconds without players before the first client starts
#define EMPTY_TIME 20
#define JOIN_TIMEOUT 420

// as in initServer.sqf, mission.sqm (AI unit) and below (client 2)
#define NUMBER_SERVICE "5550100"
#define NUMBER_AI "0800777"
// 8 digits like a personal number: messages to it wait until somebody has it
#define NUMBER_CLIENT2 "80022222"

if ( !isServer || { !canSuspend } ) exitWith {};

mptest_options = (loadFile "scenario.txt") splitString toString [10, 13];

private _fnc_runner = { diag_log text ("[MPTEST_RUNNER] " + _this) };

private _fnc_check = {
    params ["_test", "_ok", "_details"];
    [_test, ["FAIL", "PASS"] select _ok, "2P " + _details] call mptest_fnc_log;
};

private _fnc_info = {
    params ["_test", "_details"];
    [_test, "INFO", "2P " + _details] call mptest_fnc_log;
};

private _fnc_waitFor = {
    params ["_condition", "_timeout"];
    private _end = diag_tickTime + _timeout;
    waitUntil { uiSleep 0.25; (call _condition) || { diag_tickTime > _end } };
    call _condition
};

private _fnc_players = { allPlayers - entities "HeadlessClient_F" };

// one step on a client, returns its answer ([] when none came)
mptest_askCount = 0;
private _fnc_ask = {
    params ["_unit", "_action", ["_arguments", []], ["_timeout", 30]];
    mptest_askCount = mptest_askCount + 1;
    private _key = format ["mptest_answer_%1", mptest_askCount];
    [_key, _action, _arguments] remoteExec ["mptest_fnc_scenarioClient", _unit];
    [{ !isNil { missionNamespace getVariable _key } }, _timeout] call _fnc_waitFor;
    private _answer = missionNamespace getVariable [_key, []];
    if ( _answer isEqualTo [] ) then { ["E01", false, format ["client answer | nothing for '%1' within %2 s", _action, _timeout]] call _fnc_check };
    _answer
};

// wait for the client's own signal (initPlayerLocal.sqf), never for a fixed time after the join
private _fnc_clientUp = {
    params ["_unit"];
    [{ _unit getVariable ["mptest_clientUp", false] }, 180] call _fnc_waitFor
};

// all phones of a unit as the server sees them, sorted
private _fnc_phones = {
    params ["_unit"];
    private _phones = (items _unit) select { "ZRN_Phone" in _x };
    _phones sort true;
    _phones
};

private _fnc_sorted = {
    private _list = +_this;
    _list sort true;
    _list
};

// one value of the server's data of a number
private _fnc_sim = {
    params ["_number", "_entry", "_default"];
    (zrn_phone_sims getOrDefault [_number, createHashMap]) getOrDefault [_entry, _default]
};

// what a client knows about its phones <HASHMAP>, waits up to 5 s for the given number of missed calls
private _fnc_state = {
    params ["_unit", ["_minMissed", 0]];
    createHashMapFromArray ([_unit, "state", [_minMissed]] call _fnc_ask)
};

// a client calls a number, checks the result it sees and the event on the server
private _fnc_call = {
    params ["_test", "_name", "_unit", "_device", "_number", "_expected", ["_limit", 12]];
    private _events = count mptest_called;
    private _answer = [_unit, "call", [_device, _number, _limit], _limit + 15] call _fnc_ask;
    _answer params [["_opened", false], ["_typed", ""], ["_callResult", "no answer"]];
    [_test, _opened && { _typed isEqualTo _number } && { _callResult isEqualTo _expected }, format ["%1, result | %2, expected %3 | %4", _name, _callResult, _expected, _answer]] call _fnc_check;

    // not raised for explosives
    if ( _expected isEqualTo "ended" ) exitWith {
        [_test, count mptest_called == _events, format ["%1, no event | %2", _name, mptest_called select [_events]]] call _fnc_check;
    };
    private _event = [_unit, zrn_phone_deviceNumbers getOrDefault [_device, "?"], _number, _expected];
    [_test, (mptest_called select [_events]) isEqualTo [_event], format ["%1, event on the server | %2", _name, mptest_called select [_events]]] call _fnc_check;
};

// a client calls the phone of the other one: busy, and a missed call only there. Returns the other one's state after it
private _fnc_callPhone = {
    params ["_test", "_name", "_from", "_fromDevice", "_to", "_toDevice", ["_ringsUI", [0, 0]]];
    private _toNumber = zrn_phone_deviceNumbers getOrDefault [_toDevice, "?"];
    private _fromNumber = zrn_phone_deviceNumbers getOrDefault [_fromDevice, "?"];
    private _fromBefore = [_from] call _fnc_state;
    private _toBefore = [_to] call _fnc_state;

    [_test, _name, _from, _fromDevice, _toNumber, "busy"] call _fnc_call;

    private _missed = _toBefore getOrDefault ["missed", 0];
    // the short tone follows a second after the ringing and has to be noticed first
    uiSleep 2;
    private _toAfter = [_to, _missed + 1] call _fnc_state;
    private _fromAfter = [_from] call _fnc_state;

    [_test,
        (_toAfter getOrDefault ["missed", -1]) == _missed + 1 && { (_toAfter getOrDefault ["lastMissed", []]) isEqualTo [_toDevice, _fromNumber] },
        format ["%1, missed call reaches the holder | %2 before, %3 after, last %4", _name, _missed, _toAfter getOrDefault ["missed", -1], _toAfter getOrDefault ["lastMissed", []]]
    ] call _fnc_check;
    [_test,
        (_fromAfter getOrDefault ["missed", -1]) isEqualTo (_fromBefore getOrDefault ["missed", -2]) && { private _more = createHashMapFromArray (_fromBefore getOrDefault ["unread", []]); ((_fromAfter getOrDefault ["unread", [["", 1]]]) findIf { (_x select 1) > (_more getOrDefault [_x select 0, 0]) }) == -1 },
        format ["%1, nothing for the caller | missed %2, unread %3", _name, _fromAfter getOrDefault ["missed", -1], _fromAfter getOrDefault ["unread", []]]
    ] call _fnc_check;

    // only the called phone has one more
    private _unread = createHashMapFromArray (_toBefore getOrDefault ["unread", []]);
    _unread set [_toDevice, (_unread getOrDefault [_toDevice, 0]) + 1];
    _unread = ((keys _unread) apply { [_x, _unread get _x] }) call _fnc_sorted;
    private _unreadAfter = (_toAfter getOrDefault ["unread", []]) call _fnc_sorted;
    [_test, _unreadAfter isEqualTo _unread, format ["%1, unread calls | %2, expected %3", _name, _unreadAfter, _unread]] call _fnc_check;

    private _entry = ([_toNumber, "log", []] call _fnc_sim) param [0, []];
    [_test, (_entry select [0, 2]) isEqualTo [_fromNumber, 2], format ["%1, call list on the server | %2", _name, _entry]] call _fnc_check;

    // both hear the ringing during the call, and it has stopped on both machines
    {
        _x params ["_who", "_before", "_after"];
        private _starts = (_after getOrDefault ["starts", []]) select [count (_before getOrDefault ["starts", []])];
        private _stops = (_after getOrDefault ["stops", []]) select [count (_before getOrDefault ["stops", []])];
        [_test,
            _starts isEqualTo [[_toDevice, _to]] && { _stops isEqualTo [_toDevice] } && { (_after getOrDefault ["ringingNow", -1]) == 0 },
            format ["%1, ringing starts and stops at the %2 | started %3, stopped %4, still ringing %5", _name, _who, _starts, _stops, _after getOrDefault ["ringingNow", -1]]
        ] call _fnc_check;
    } forEach [["caller", _fromBefore, _fromAfter], ["called one", _toBefore, _toAfter]];

    // the short tone in a vehicle goes through an event to everybody in it. [caller, called]
    private _heard = [
        (_fromAfter getOrDefault ["ringUI", 0]) - (_fromBefore getOrDefault ["ringUI", 0]),
        (_toAfter getOrDefault ["ringUI", 0]) - (_toBefore getOrDefault ["ringUI", 0])
    ];
    [_test, _heard isEqualTo _ringsUI, format ["%1, ringing inside a vehicle | caller and called %2, expected %3", _name, _heard, _ringsUI]] call _fnc_check;

    // the phone rings, it is neither silent nor vibrating. The sound itself can only be seen if sounds have IDs with -noSound
    private _alert = _toAfter getOrDefault ["alert", []];
    private _rings = (_toAfter getOrDefault ["rings", []]) select [count (_toBefore getOrDefault ["rings", []])];
    private _ringsCaller = (_fromAfter getOrDefault ["rings", []]) select [count (_fromBefore getOrDefault ["rings", []])];
    [_test, (_alert param [1, -1]) > 0, format ["%1, phone is set to ring | %2", _name, _alert]] call _fnc_check;
    if ( _rings isNotEqualTo [] ) then {
        [_test, true, format ["%1, ringtone started for the holder | %2, at the caller %3", _name, _rings, _ringsCaller]] call _fnc_check;
    } else {
        [_test, format ["%1, ringtone not seen | sounds have IDs: %2, at the caller %3", _name, _toAfter getOrDefault ["soundIDs", false], _ringsCaller]] call _fnc_info;
    };

    _toAfter
};

// one phone as its holder knows it <HASHMAP>
private _fnc_phone = {
    params ["_unit", "_device"];
    createHashMapFromArray ([_unit, "phone", [_device]] call _fnc_ask)
};

// messages of a number on the server: [other side, text, type], newest first
private _fnc_messages = {
    params ["_number"];
    ([_number, "messages", []] call _fnc_sim) apply { [_x select 1, _x select 2, _x select 4] }
};

// texts that still wait for a number
private _fnc_pending = {
    params ["_number"];
    ((zrn_phone_pending getOrDefault [_number, [0, []]]) select 1) apply { _x select 1 }
};

// both see the phones of the units like the server does
private _fnc_sees = {
    params ["_test", "_name", "_client", "_units"];
    private _expected = _units apply { [_x] call _fnc_phones };
    private _seen = [];
    // the inventory of other units arrives a moment later
    for "_try" from 1 to 5 do {
        _seen = (([_client, "see", [_units]] call _fnc_ask) param [0, []]) apply { _x call _fnc_sorted };
        if ( _seen isEqualTo _expected ) exitWith {};
        uiSleep 1;
    };
    [_test, _seen isEqualTo _expected && { _expected findIf { _x isEqualTo [] } == -1 }, format ["%1 | %2, server %3", _name, _seen, _expected]] call _fnc_check;
};

if ( mptest_options findIf { _x in ["skipVehicle", "skipExplosive", "skipRespawn"] } != -1 ) then {
    ["E01", format ["shortened round | %1", mptest_options select [1]]] call _fnc_info;
};

// ---------------------------------------------------------------- P01 empty server
uiSleep EMPTY_TIME;
["E01", (call _fnc_players) isEqualTo [], format ["empty server | %1 players after %2 s", count (call _fnc_players), EMPTY_TIME]] call _fnc_check;
["P01", mptest_registered && { NUMBER_SERVICE in zrn_phone_services }, format ["number registered by script | %1, numbers %2", mptest_registered, keys zrn_phone_services]] call _fnc_check;

private _phonesAI = [mptest_ai] call _fnc_phones;
private _deviceAI = _phonesAI param [0, ""];
private _numberAI = [mptest_ai] call zrn_phone_fnc_getNumber;
["P01", count _phonesAI == 1 && { "ZRN_Phone_" in _deviceAI }, format ["phone of the AI unit was swapped | %1, attribute '%2'", _phonesAI, mptest_ai getVariable ["zrn_phone_number", ""]]] call _fnc_check;
["P01", _numberAI isEqualTo NUMBER_AI, format ["number of the AI unit | '%1', numbers %2", _numberAI, keys zrn_phone_sims]] call _fnc_check;

// for P19 to P21, set up while nobody is there: both clients are late joiners for this
[1, objNull, {
    params ["_phone", "_args"];
    [_phone, _args select 0, _args select 1] call zrn_phone_fnc_addContact;
}, ["Zentrale", "5550111"], true] call zrn_phone_fnc_forEachPhone;
mptest_found = [];
mptest_talks = [];
mptest_ends = [];
mptest_object = createVehicle ["Land_File1_F", [1710, 5195, 0], [], 0, "CAN_COLLIDE"];
publicVariable "mptest_object";
private _hidden = [mptest_object, "55550301", { mptest_found pushBack _this }, "mptest", false] call zrn_phone_fnc_addPhoneObject;
["P20", _hidden isEqualTo "55550301", format ["phone hidden in an object | %1", _hidden]] call _fnc_check;
"EMPTY checked" call _fnc_runner;

// ---------------------------------------------------------------- client 1
"START client1" call _fnc_runner;
if !( [{ count (call _fnc_players) >= 1 }, JOIN_TIMEOUT] call _fnc_waitFor ) exitWith {
    ["E01", false, format ["first client joined | not within %1 s", JOIN_TIMEOUT]] call _fnc_check;
    "DONE" call _fnc_runner;
};
private _player1 = (call _fnc_players) select 0;
[_player1] call _fnc_clientUp;
([_player1, "ready", [], 90] call _fnc_ask) params [["_checks1", false], ["_jip1", false], ["_fps1", 0], ["_local1", false]];
["E01", _checks1 && _local1, format ["client 1 ready | start checks done %1, unit local %2, %3 fps", _checks1, _local1, _fps1]] call _fnc_check;
private _owner1 = owner _player1;

// only player_1 has a phone in mission.sqm. In another slot everything below would fail for the wrong reason
private _slot = _player1 isEqualTo (missionNamespace getVariable ["player_1", objNull]);
["E01", _slot, format ["client 1 has slot player_1 | %1", _player1]] call _fnc_check;
if ( !_slot ) exitWith { "DONE" call _fnc_runner };

// ---------------------------------------------------------------- P02 personal phone at the join
[{ ([_player1] call _fnc_phones) findIf { "ZRN_Phone_" in _x } != -1 }, 30] call _fnc_waitFor;
private _phones1 = [_player1] call _fnc_phones;
["P02", count _phones1 == 1 && { "ZRN_Phone_" in (_phones1 select 0) }, format ["phone from the mission was swapped | %1", _phones1]] call _fnc_check;

// nothing below works without a phone: go on with one given now, so that the round isn't lost
if ( _phones1 isEqualTo [] ) then {
    [_player1, "add", [1]] call _fnc_ask;
    _phones1 = [_player1] call _fnc_phones;
};
private _device1 = _phones1 param [0, ""];
private _number1 = zrn_phone_deviceNumbers getOrDefault [_device1, "?"];
private _state1 = [_player1] call _fnc_state;
["P02", (_state1 getOrDefault ["numbers", []]) isEqualTo [[_device1, _number1]], format ["client and server have the same number | client %1, server %2", _state1 getOrDefault ["numbers", []], [_device1, _number1]]] call _fnc_check;

// the UID itself never goes to the log
private _uid1 = getPlayerUID _player1;
["P02", _uid1 isNotEqualTo "", format ["UID known on the server | %1", _uid1 isNotEqualTo ""]] call _fnc_check;
private _derived = "";
isNil {
    // as if no number was taken
    private _sims = zrn_phone_sims;
    zrn_phone_sims = createHashMap;
    _derived = [_uid1] call zrn_phone_fnc_generateNumber;
    zrn_phone_sims = _sims;
};
["P02", _number1 isEqualTo _derived, format ["number comes from the UID | %1, expected %2", _number1, _derived]] call _fnc_check;
["P02", (zrn_phone_personalNumbers getOrDefault [_uid1, ""]) isEqualTo (zrn_phone_deviceNumbers getOrDefault [_device1, "-"]), format ["personal phone on the server | %1", values zrn_phone_personalNumbers]] call _fnc_check;
// the client may ask twice at the join ("unit" and "loadout" event), so more than one is fine as long as they are the same
["P02", mptest_ready isNotEqualTo [] && { mptest_ready findIf { _x isNotEqualTo [_player1, _number1] } == -1 }, format ["ready event on the server | %1", mptest_ready]] call _fnc_check;

// ---------------------------------------------------------------- P03 number registered by script
["P03", "client 1 calls", _player1, _device1, NUMBER_SERVICE, "connected"] call _fnc_call;
uiSleep 0.5;
["P03", mptest_service isEqualTo [[[_player1, _number1, NUMBER_SERVICE, "mptest", ""], true, false]], format ["code ran once on the server, unscheduled | %1", mptest_service]] call _fnc_check;
["P03", "unknown number", _player1, _device1, "999999", "unavailable"] call _fnc_call;

// ---------------------------------------------------------------- P04 phone lost, two neutral phones at once
private _simCount = count zrn_phone_sims;
private _remove = [_player1, "remove", [_device1]] call _fnc_ask;
private _gone = [{ ([_player1] call _fnc_phones) isEqualTo [] }, 10] call _fnc_waitFor;
["P04", _gone && { _remove param [0, false] }, format ["phone gone | client %1, server %2", _remove, [_player1] call _fnc_phones]] call _fnc_check;
private _add = [_player1, "add", [1]] call _fnc_ask;
uiSleep 0.5;
["P04", (_add param [0, false]) && { ([_player1] call _fnc_phones) isEqualTo [_device1] }, format ["same phone again | %1, client %2, server %3", _device1, _add, [_player1] call _fnc_phones]] call _fnc_check;
["P04", count zrn_phone_sims == _simCount, format ["no new number | %1 before, %2 after", _simCount, count zrn_phone_sims]] call _fnc_check;

[_player1, "remove", [_device1]] call _fnc_ask;
[{ ([_player1] call _fnc_phones) isEqualTo [] }, 10] call _fnc_waitFor;
_add = [_player1, "add", [2]] call _fnc_ask;
uiSleep 0.5;
_phones1 = [_player1] call _fnc_phones;
private _device1b = (_phones1 - [_device1]) param [0, ""];
private _number1b = zrn_phone_deviceNumbers getOrDefault [_device1b, "?"];
["P04", (_add param [0, false]) && { count _phones1 == 2 } && { _device1 in _phones1 } && { "ZRN_Phone_" in _device1b }, format ["two at once, two classes | client %1, server %2", _add, _phones1]] call _fnc_check;
["P04", _number1b != "?" && { _number1b != _number1 } && { count zrn_phone_sims == _simCount + 1 }, format ["two at once, two numbers | %1 and %2, %3 numbers", _number1, _number1b, count zrn_phone_sims]] call _fnc_check;

// ---------------------------------------------------------------- P13 message to a friend who hasn't joined yet
// real delivery times, but no pings between the calls
zrn_phone_deliveryTime = 3;
zrn_phone_pingInterval = 0;
private _write = [_player1, "write", [_device1, NUMBER_CLIENT2, "bis gleich"]] call _fnc_ask;
["P13", _write isEqualTo ["sending", "sent"], format ["client 1 writes to a number nobody has | %1", _write]] call _fnc_check;
uiSleep 4;
private _phone1 = [_player1, _device1] call _fnc_phone;
["P13", ([NUMBER_CLIENT2] call _fnc_pending) isEqualTo ["bis gleich"], format ["message waits on the server | %1", [NUMBER_CLIENT2] call _fnc_pending]] call _fnc_check;
["P13", ((_phone1 getOrDefault ["messages", []]) param [0, []]) isEqualTo [NUMBER_CLIENT2, "bis gleich", 0], format ["sent, but not delivered at client 1 | %1", _phone1 getOrDefault ["messages", []]]] call _fnc_check;
private _contact = [_player1, "Freund", NUMBER_CLIENT2] call zrn_phone_fnc_addContact;
uiSleep 1;
_phone1 = [_player1, _device1] call _fnc_phone;
["P13", _contact == 1 && { (_phone1 getOrDefault ["contacts", []]) findIf { (_x select [0, 2]) isEqualTo ["Freund", NUMBER_CLIENT2] } != -1 }, format ["contact of the mission reaches client 1 | %1", _phone1 getOrDefault ["contacts", []]]] call _fnc_check;
["P13", "client 1 calls the friend", _player1, _device1, NUMBER_CLIENT2, "unreachable"] call _fnc_call;

// ---------------------------------------------------------------- P05 client 2 joins in progress
["P10", "AI unit on client 1", _player1, [mptest_ai]] call _fnc_sees;
"START client2" call _fnc_runner;
if !( [{ count (call _fnc_players) >= 2 }, JOIN_TIMEOUT] call _fnc_waitFor ) exitWith {
    ["E01", false, format ["second client joined | not within %1 s", JOIN_TIMEOUT]] call _fnc_check;
    "DONE" call _fnc_runner;
};
private _player2 = ((call _fnc_players) - [_player1]) select 0;
[_player2] call _fnc_clientUp;
([_player2, "ready", [], 90] call _fnc_ask) params [["_checks2", false], ["_jip2", false], ["_fps2", 0], ["_local2", false]];
["E01", _checks2 && _jip2 && _local2, format ["client 2 ready | start checks done %1, joined in progress %2, unit local %3, %4 fps", _checks2, _jip2, _local2, _fps2]] call _fnc_check;
["P05", format ["shared Steam account | same UID: %1", getPlayerUID _player2 isEqualTo _uid1]] call _fnc_info;

["P05", ([_player2] call _fnc_phones) isEqualTo [], format ["no phone before | %1", [_player2] call _fnc_phones]] call _fnc_check;
["P05", "late joiner sees the phones of client 1", _player2, [_player1]] call _fnc_sees;
["P10", "AI unit on client 2", _player2, [mptest_ai]] call _fnc_sees;

_player2 setVariable ["zrn_phone_number", "8002 2222", true];
_add = [_player2, "add", [1]] call _fnc_ask;
uiSleep 0.5;
private _phones2 = [_player2] call _fnc_phones;
private _device2 = _phones2 param [0, ""];
private _state2 = [_player2] call _fnc_state;
["P05", (_add param [0, false]) && { count _phones2 == 1 } && { !(_device2 in [_device1, _device1b, _deviceAI]) }, format ["own phone | client %1, server %2, client 1 %3", _add, _phones2, _phones1]] call _fnc_check;
["P05", (_state2 getOrDefault ["numbers", []]) isEqualTo [[_device2, NUMBER_CLIENT2]] && { (zrn_phone_deviceNumbers getOrDefault [_device2, "?"]) isEqualTo NUMBER_CLIENT2 }, format ["number from the mission | client %1, server %2", _state2 getOrDefault ["numbers", []], zrn_phone_deviceNumbers getOrDefault [_device2, "?"]]] call _fnc_check;
["P05", values zrn_phone_personalNumbers isEqualTo [zrn_phone_deviceNumbers get _device1], format ["personal phone still the one of client 1 | %1", values zrn_phone_personalNumbers]] call _fnc_check;
["P05", "client 1 sees the phone of the late joiner", _player1, [_player2]] call _fnc_sees;

// ---------------------------------------------------------------- P13 the friend is there
[{ !(NUMBER_CLIENT2 in zrn_phone_pending) }, 10] call _fnc_waitFor;
uiSleep 1;
private _phone2 = [_player2, _device2] call _fnc_phone;
_phone1 = [_player1, _device1] call _fnc_phone;
["P13", (_phone2 getOrDefault ["messages", []]) isEqualTo [[_number1, "bis gleich", 2]], format ["waiting message reaches the late joiner once | %1", _phone2 getOrDefault ["messages", []]]] call _fnc_check;
["P13", ((_phone1 getOrDefault ["messages", []]) param [0, []]) isEqualTo [NUMBER_CLIENT2, "bis gleich", 3], format ["delivery report at client 1 | %1", _phone1 getOrDefault ["messages", []]]] call _fnc_check;

// ---------------------------------------------------------------- P14 messages between the clients
private _read = [_player2, "read", [_device2]] call _fnc_ask;
uiSleep 0.5;
["P14", _read isEqualTo ["read", "bis gleich"] && { ([NUMBER_CLIENT2] call _fnc_messages) isEqualTo [[_number1, "bis gleich", 1]] }, format ["client 2 reads it, server knows | %1, %2", _read, [NUMBER_CLIENT2] call _fnc_messages]] call _fnc_check;
_write = [_player2, "write", [_device2, _number1, "bin da"]] call _fnc_ask;
[{ !(_number1 in zrn_phone_pending) }, 10] call _fnc_waitFor;
uiSleep 1;
_phone1 = [_player1, _device1] call _fnc_phone;
_phone2 = [_player2, _device2] call _fnc_phone;
["P14", _write isEqualTo ["sending", "sent"] && { ((_phone1 getOrDefault ["messages", []]) param [0, []]) isEqualTo [NUMBER_CLIENT2, "bin da", 2] }, format ["answer reaches client 1 | %1, %2", _write, _phone1 getOrDefault ["messages", []]]] call _fnc_check;
["P14", ((_phone2 getOrDefault ["messages", []]) param [0, []]) isEqualTo [_number1, "bin da", 3], format ["delivery report at client 2 | %1", _phone2 getOrDefault ["messages", []]]] call _fnc_check;

// from a script to everybody, spread by the delivery time
private _sent = [call _fnc_players, "Lage", "HQ"] call zrn_phone_fnc_sendMessage;
[{ !(_number1 in zrn_phone_pending) && { !(NUMBER_CLIENT2 in zrn_phone_pending) } }, 10] call _fnc_waitFor;
uiSleep 1;
_phone1 = [_player1, _device1] call _fnc_phone;
_phone2 = [_player2, _device2] call _fnc_phone;
private _tops = [_phone1, _phone2] apply { (_x getOrDefault ["messages", []]) param [0, []] };
["P14", _sent == 2 && { _tops isEqualTo [["HQ", "Lage", 2], ["HQ", "Lage", 2]] }, format ["script writes to both | %1, %2", _sent, _tops]] call _fnc_check;
private _foreign = [(_phone1 getOrDefault ["events", []]) findIf { (_x select 0) isEqualTo _device2 }, (_phone2 getOrDefault ["events", []]) findIf { (_x select 0) in [_device1, _device1b] }];
["P14", _foreign isEqualTo [-1, -1], format ["messages only go to the holder | %1", _foreign]] call _fnc_check;
["P14", (_phone1 getOrDefault ["api", []]) isEqualTo [0, 0] && { (_phone2 getOrDefault ["api", []]) isEqualTo [0, 0] } && { count mptest_messaged == 2 }, format ["API events only on the server | clients %1, %2, server %3", _phone1 getOrDefault ["api", []], _phone2 getOrDefault ["api", []], count mptest_messaged]] call _fnc_check;

// ---------------------------------------------------------------- P06 calls between the clients
["P06", "client 1 calls client 2", _player1, _device1, _player2, _device2] call _fnc_callPhone;
private _look = [_player2, "look", [_device2, 1, _number1]] call _fnc_ask;
["P06", (_look select [0, 4]) isEqualTo [true, true, true, true], format ["screen of client 2 | opened, missed call shown, caller in the list, read: %1", _look]] call _fnc_check;
["P06", "client 2 calls client 1", _player2, _device2, _player1, _device1] call _fnc_callPhone;

// hanging up early is a missed call too and stops the ringing at once
private _hangBefore = [_player2] call _fnc_state;
private _hangUp = [_player1, "hangUp", [_device1, zrn_phone_deviceNumbers get _device2]] call _fnc_ask;
private _hangAfter = [_player2, (_hangBefore getOrDefault ["missed", 0]) + 1] call _fnc_state;
["P06", _hangUp isEqualTo ["calling", "idle"], format ["client 1 hangs up early | %1", _hangUp]] call _fnc_check;
["P06",
    (_hangAfter getOrDefault ["missed", -1]) == (_hangBefore getOrDefault ["missed", -2]) + 1 &&
    { count (_hangAfter getOrDefault ["stops", []]) == count (_hangBefore getOrDefault ["stops", []]) + 1 } &&
    { (_hangAfter getOrDefault ["ringingNow", -1]) == 0 } && { count zrn_phone_calls == 0 },
    format ["early hang up is one missed call and stops the ringing | missed %1, %2, stops %3, ringing %4", _hangBefore getOrDefault ["missed", -1], _hangAfter getOrDefault ["missed", -1], _hangAfter getOrDefault ["stops", []], _hangAfter getOrDefault ["ringingNow", -1]]
] call _fnc_check;
uiSleep 3;
private _hangLater = [_player2] call _fnc_state;
["P06", (_hangLater getOrDefault ["missed", -1]) == (_hangAfter getOrDefault ["missed", -2]), "no second missed call after hanging up"] call _fnc_check;

// two callers at once: the AI unit first, client 1 a moment later. The phone goes on ringing after the first call has ended
private _twoBefore = [_player2] call _fnc_state;
isNil { [mptest_ai, _deviceAI, zrn_phone_deviceNumbers get _device2] call zrn_phone_fnc_dial };
private _twoCall = [_player1, "call", [_device1, zrn_phone_deviceNumbers get _device2]] call _fnc_ask;
private _twoAfter = [_player2, (_twoBefore getOrDefault ["missed", 0]) + 2] call _fnc_state;
private _twoStarts = (_twoAfter getOrDefault ["starts", []]) select [count (_twoBefore getOrDefault ["starts", []])];
private _twoStops = (_twoAfter getOrDefault ["stops", []]) select [count (_twoBefore getOrDefault ["stops", []])];
["P06",
    (_twoAfter getOrDefault ["missed", -1]) == (_twoBefore getOrDefault ["missed", -2]) + 2 &&
    { _twoStarts isEqualTo [[_device2, _player2], [_device2, _player2]] } && { _twoStops isEqualTo [_device2, _device2] } &&
    { (_twoAfter getOrDefault ["ringingNow", -1]) == 0 } && { count zrn_phone_calls == 0 },
    format ["two callers at once | call %1, missed %2, %3, started %4, stopped %5, ringing %6", _twoCall, _twoBefore getOrDefault ["missed", -1], _twoAfter getOrDefault ["missed", -1], _twoStarts, _twoStops, _twoAfter getOrDefault ["ringingNow", -1]]
] call _fnc_check;

// ---------------------------------------------------------------- P24 clients talk to each other, with a silent voice system
private _fnc_talkOf = { params ["_unit"]; ([_unit, "talk"] call _fnc_ask) params [["_state", ""], ["_other", ""], ["_links", []], ["_isOpen", false]]; [_state, _other, _links, _isOpen] };
private _fnc_bothOver = { [{ count zrn_phone_conversations == 0 && { count zrn_phone_voiceLinks == 0 } }, 5] call _fnc_waitFor };
// starts a call of client 1 that client 2 answers
private _fnc_connect = {
    ["mptest_callAnswer", "startCall", [_device1, NUMBER_CLIENT2, "talking", 15]] remoteExec ["mptest_fnc_scenarioClient", _player1];
    private _answer = [_player2, "answer", [_device2, "call"]] call _fnc_ask;
    [{ count zrn_phone_conversations == 2 }, 5] call _fnc_waitFor;
    uiSleep 1.5;
    _answer
};
missionNamespace setVariable ["mptest_voice", true, true];
private _rooms = [[_player1, "room", ["A"]] call _fnc_ask, [_player2, "room", ["B"]] call _fnc_ask];
uiSleep 1;
["P24", _rooms isEqualTo [["A"], ["B"]] && { count zrn_phone_voiceRooms == 2 }, format ["both report their room | %1, server %2", _rooms, zrn_phone_voiceRooms]] call _fnc_check;
["P24", "different rooms", _player1, _device1, NUMBER_CLIENT2, "busy"] call _fnc_call;
[_player2, "room", ["A"]] call _fnc_ask;
uiSleep 1;

private _events = count mptest_called;
private _answer = call _fnc_connect;
private _talk1 = [_player1] call _fnc_talkOf;
private _talk2 = [_player2] call _fnc_talkOf;
private _linkID = ((mptest_serverLinks param [0, []]) param [1, ""]);
["P24", (_answer select [0, 2]) isEqualTo [_number1, "talking"] && { (_talk1 select [0, 2]) isEqualTo ["talking", NUMBER_CLIENT2] } && { (_talk2 select [0, 2]) isEqualTo ["talking", _number1] }, format ["client 2 answers client 1 | %1, %2, %3", _answer, _talk1, _talk2]] call _fnc_check;
["P24", _linkID isNotEqualTo "" && { mptest_serverLinks isEqualTo [["start", _linkID, [_player1, _player2], [1, 1]]] }, format ["voice link on the server | %1", mptest_serverLinks]] call _fnc_check;
["P24", (_talk1 select 2) isEqualTo [["start", _linkID, _player2, 1]] && { (_talk2 select 2) isEqualTo [["start", _linkID, _player1, 1]] }, format ["voice link on the clients | %1, %2", _talk1 select 2, _talk2 select 2]] call _fnc_check;
["P24", (mptest_called select [_events]) isEqualTo [[_player1, _number1, NUMBER_CLIENT2, "connected"]], format ["one event, connected | %1", mptest_called select [_events]]] call _fnc_check;
private _logs = [([_number1, "log", []] call _fnc_sim) param [0, []], ([NUMBER_CLIENT2, "log", []] call _fnc_sim) param [0, []]] apply { _x select [0, 2] };
["P24", _logs isEqualTo [[NUMBER_CLIENT2, 1], [_number1, 4]], format ["call lists | %1", _logs]] call _fnc_check;
// longer than a call may ring
uiSleep 25;
["P24", count zrn_phone_conversations == 2 && { count zrn_phone_calls == 0 }, format ["still connected after 25 s | %1", keys zrn_phone_conversations]] call _fnc_check;

[NUMBER_CLIENT2, 2] call zrn_phone_fnc_setReception;
uiSleep 2;
_talk1 = [_player1] call _fnc_talkOf;
_talk2 = [_player2] call _fnc_talkOf;
["P24", (mptest_serverLinks param [1, []]) isEqualTo ["update", _linkID, [1, 0.4]] && { ((_talk2 select 2) param [1, []]) isEqualTo ["update", _linkID, 0.4] }, format ["worse reception of client 2 | server %1, clients %2, %3", mptest_serverLinks, _talk1 select 2, _talk2 select 2]] call _fnc_check;
[NUMBER_CLIENT2, 5] call zrn_phone_fnc_setReception;
uiSleep 1;

[_player2, "endTalk"] call _fnc_ask;
call _fnc_bothOver;
uiSleep 0.5;
_talk1 = [_player1] call _fnc_talkOf;
_talk2 = [_player2] call _fnc_talkOf;
["P24", (_talk1 select 0) isEqualTo "result" && { (_talk1 select 1) isEqualTo "" } && { count zrn_phone_voiceLinks == 0 }, format ["client 2 hangs up, client 1 notices | %1", _talk1]] call _fnc_check;
["P24", { ((_x select 2) select { (_x select 0) isEqualTo "stop" }) isEqualTo [["stop", _linkID]] } count [_talk1, _talk2] == 2 && { { (_x select 0) isEqualTo "stop" } count mptest_serverLinks == 1 }, format ["voice link ends once everywhere | %1, %2, %3", _talk1 select 2, _talk2 select 2, mptest_serverLinks]] call _fnc_check;
[_player1, "close"] call _fnc_ask;

// the room changes
call _fnc_connect;
["P24", count zrn_phone_conversations == 2, "connected again"] call _fnc_check;
[_player2, "room", ["B"]] call _fnc_ask;
["P24", call _fnc_bothOver, "ends when client 2 changes the room"] call _fnc_check;
{ [_x, "close"] call _fnc_ask } forEach [_player1, _player2];
[_player2, "room", ["A"]] call _fnc_ask;
uiSleep 1;

// declined, and nobody answers
private _missedBefore = ([_player2] call _fnc_state) getOrDefault ["missed", -1];
_events = count mptest_called;
["mptest_callAnswer", "startCall", [_device1, NUMBER_CLIENT2, "result", 15]] remoteExec ["mptest_fnc_scenarioClient", _player1];
_answer = [_player2, "answer", [_device2, "clear"]] call _fnc_ask;
uiSleep 1.5;
_talk1 = [_player1] call _fnc_talkOf;
["P24", (_answer param [0, ""]) isEqualTo _number1 && { (_talk1 select 0) isEqualTo "result" } && { (mptest_called select [_events]) isEqualTo [[_player1, _number1, NUMBER_CLIENT2, "busy"]] } && { count zrn_phone_calls == 0 }, format ["declined | %1, %2, %3", _answer, _talk1, mptest_called select [_events]]] call _fnc_check;
["P24", (([_player2] call _fnc_state) getOrDefault ["missed", -2]) == _missedBefore, "declined call isn't shown as missed"] call _fnc_check;
[_player1, "close"] call _fnc_ask;
["P24", "nobody answers", _player1, _device1, NUMBER_CLIENT2, "no_answer", 30] call _fnc_call;
["P24", (([_player2, _missedBefore + 1] call _fnc_state) getOrDefault ["missed", -2]) == _missedBefore + 1, "one missed call after 24 s"] call _fnc_check;

// no free line
mptest_noLine = true;
_events = count mptest_called;
["mptest_callAnswer", "startCall", [_device1, NUMBER_CLIENT2, "result", 15]] remoteExec ["mptest_fnc_scenarioClient", _player1];
[_player2, "answer", [_device2, "call"]] call _fnc_ask;
uiSleep 1;
["P24", (mptest_called select [_events]) isEqualTo [[_player1, _number1, NUMBER_CLIENT2, "busy"]] && { count zrn_phone_conversations == 0 }, format ["no free line | %1", mptest_called select [_events]]] call _fnc_check;
mptest_noLine = false;
{ [_x, "close"] call _fnc_ask } forEach [_player1, _player2];

// switched off during the conversation
call _fnc_connect;
[_number1, false] call zrn_phone_fnc_setPower;
["P24", call _fnc_bothOver, "ends when a phone is switched off"] call _fnc_check;
[_number1, true] call zrn_phone_fnc_setPower;
{ [_x, "close"] call _fnc_ask } forEach [_player1, _player2];
missionNamespace setVariable ["mptest_voice", false, true];
// both forget their rooms, the tests below expect a busy signal
uiSleep 3;
["P24", { count _x == 0 } count (values zrn_phone_voiceRooms) == 2, format ["no voice system any more | %1", zrn_phone_voiceRooms]] call _fnc_check;

// ---------------------------------------------------------------- P07 the second phone of client 1 changes hands
private _missedBefore = ([_player2] call _fnc_state) getOrDefault ["missed", 0];
_simCount = count zrn_phone_sims;
[_player1, "remove", [_device1b]] call _fnc_ask;
[{ !(_device1b in ([_player1] call _fnc_phones)) }, 10] call _fnc_waitFor;
private _take = [_player2, "take", [_device1b]] call _fnc_ask;
uiSleep 0.5;
_state2 = [_player2] call _fnc_state;
["P07",
    (_take param [0, false]) && { ([_player2] call _fnc_phones) isEqualTo ([_device2, _device1b] call _fnc_sorted) } && { [_device1b, _number1b] in (_state2 getOrDefault ["numbers", []]) },
    format ["client 2 has the phone with its number | %1, client %2, server %3", _number1b, _state2 getOrDefault ["numbers", []], [_player2] call _fnc_phones]
] call _fnc_check;
["P07", count zrn_phone_sims == _simCount && { ([_number1b, "holder", objNull] call _fnc_sim) isEqualTo _player2 }, format ["server knows the new holder | %1, %2 numbers", [_number1b, "holder", objNull] call _fnc_sim, count zrn_phone_sims]] call _fnc_check;
["P07", "client 1 calls the given phone", _player1, _device1, _player2, _device1b] call _fnc_callPhone;
["P07", ([_player1] call _fnc_phones) isEqualTo [_device1], format ["client 1 keeps one phone | %1", [_player1] call _fnc_phones]] call _fnc_check;

// ---------------------------------------------------------------- P15 switched off
private _offBefore = [_player2] call _fnc_state;
// P24 has already switched the phone of client 1
private _powerBefore = ([_player1, _device1] call _fnc_phone) getOrDefault ["power", []];
private _hold = [_player2, "holdEnd", [_device2]] call _fnc_ask;
["P15", _hold isEqualTo [true, false, "off"] && { !([NUMBER_CLIENT2, "isOn", true] call _fnc_sim) }, format ["client 2 switches off, server knows | %1", _hold]] call _fnc_check;
["P15", "client 1 calls the phone that is off", _player1, _device1, NUMBER_CLIENT2, "unreachable"] call _fnc_call;
uiSleep 2;
private _offAfter = [_player2] call _fnc_state;
["P15", ["missed", "starts", "unread"] findIf { (_offBefore get _x) isNotEqualTo (_offAfter get _x) } == -1, format ["client 2 notices nothing | missed %1 and %2", _offBefore get "missed", _offAfter get "missed"]] call _fnc_check;
[_player1, "write", [_device1, NUMBER_CLIENT2, "bist du da"]] call _fnc_ask;
uiSleep 4;
_phone2 = [_player2, _device2] call _fnc_phone;
["P15", ([NUMBER_CLIENT2] call _fnc_pending) isEqualTo ["bist du da"] && { (((_phone2 getOrDefault ["messages", []]) param [0, []]) param [1, ""]) isEqualTo "Lage" }, format ["message waits | %1, client 2 has %2", [NUMBER_CLIENT2] call _fnc_pending, _phone2 getOrDefault ["messages", []]]] call _fnc_check;
_hold = [_player2, "holdEnd", [_device2]] call _fnc_ask;
[{ !(NUMBER_CLIENT2 in zrn_phone_pending) }, 10] call _fnc_waitFor;
uiSleep 1;
_phone2 = [_player2, _device2] call _fnc_phone;
_phone1 = [_player1, _device1] call _fnc_phone;
["P15", _hold isEqualTo [false, true, "idle"] && { ((_phone2 getOrDefault ["messages", []]) param [0, []]) isEqualTo [_number1, "bist du da", 2] }, format ["arrives after switching on | %1, %2", _hold, _phone2 getOrDefault ["messages", []]]] call _fnc_check;
["P15", ((_phone1 getOrDefault ["messages", []]) param [0, []]) isEqualTo [NUMBER_CLIENT2, "bist du da", 3], format ["delivery report after switching on | %1", _phone1 getOrDefault ["messages", []]]] call _fnc_check;
["P15", (_phone1 getOrDefault ["power", [0]]) isEqualTo _powerBefore, format ["client 1 gets no power event | %1", _phone1 getOrDefault ["power", []]]] call _fnc_check;

// the state belongs to the phone and goes along with it
private _off = [_number1b, false] call zrn_phone_fnc_setPower;
[_number1b, "wartet", "HQ"] call zrn_phone_fnc_sendMessage;
[_player2, "remove", [_device1b]] call _fnc_ask;
[{ !(_device1b in ([_player2] call _fnc_phones)) }, 10] call _fnc_waitFor;
[_player1, "take", [_device1b]] call _fnc_ask;
private _phone1b = [_player1, _device1b] call _fnc_phone;
["P15", _off == 1 && { (_phone1b getOrDefault ["isOn", "?"]) isEqualTo false }, format ["phone that is off changes hands | %1, on: %2", _off, _phone1b getOrDefault ["isOn", "?"]]] call _fnc_check;
[_number1b] call zrn_phone_fnc_setPower;
[{ !(_number1b in zrn_phone_pending) }, 10] call _fnc_waitFor;
uiSleep 1;
_phone1b = [_player1, _device1b] call _fnc_phone;
["P15", (_phone1b getOrDefault ["isOn", "?"]) isEqualTo true && { ((_phone1b getOrDefault ["messages", []]) param [0, []]) isEqualTo ["HQ", "wartet", 2] }, format ["new holder gets the waiting message | %1, %2", _phone1b getOrDefault ["isOn", "?"], _phone1b getOrDefault ["messages", []]]] call _fnc_check;
[_player1, "remove", [_device1b]] call _fnc_ask;
[{ !(_device1b in ([_player1] call _fnc_phones)) }, 10] call _fnc_waitFor;
[_player2, "take", [_device1b]] call _fnc_ask;

// ---------------------------------------------------------------- P16 reception on the display
[NUMBER_CLIENT2, 2] call zrn_phone_fnc_setReception;
uiSleep 1;
private _bars = [[_player2, _device2], [_player2, _device1b], [_player1, _device1]] apply { (_x call _fnc_phone) getOrDefault ["reception", -1] };
["P16", _bars isEqualTo [2, 5, 5], format ["only the chosen phone changes | %1", _bars]] call _fnc_check;
[NUMBER_CLIENT2] call zrn_phone_fnc_setReception;

// ---------------------------------------------------------------- P17 transmitting
[{ count zrn_phone_transmissions == 0 }, 10] call _fnc_waitFor;
mptest_transmitting = [];
["P17", "client 1 calls client 2", _player1, _device1, NUMBER_CLIENT2, "busy"] call _fnc_call;
[{ count zrn_phone_transmissions == 0 }, 10] call _fnc_waitFor;
private _signals = (mptest_transmitting apply { [_x select 0, _x select 1, _x select 3] }) call _fnc_sorted;
private _expectedSignals = [[_player1, _number1, true], [_player1, _number1, false], [_player2, NUMBER_CLIENT2, true], [_player2, NUMBER_CLIENT2, false]];
["P17", count _signals == 4 && { _expectedSignals findIf { !(_x in _signals) } == -1 }, format ["both phones transmit once during the call | %1", _signals]] call _fnc_check;

// ---------------------------------------------------------------- P18 what people nearby hear
private _position = getPosASL _player1;
[_player2, "goTo", [_position vectorAdd [0, 1.2, 0]]] call _fnc_ask;
[{ _player1 distance _player2 < 1.5 }, 5] call _fnc_waitFor;
private _fnc_tones = { count (([_player2, _device2] call _fnc_phone) getOrDefault ["dialTones", []]) };
{
    _x params ["_volume", "_distance", "_isHeard"];
    [_player1, "volume", [_volume]] call _fnc_ask;
    [_player2, "goTo", [_position vectorAdd [0, _distance, 0]]] call _fnc_ask;
    uiSleep 1;
    private _tones = call _fnc_tones;
    ["P18", format ["volume %1, %2 m away", _volume, _distance], _player1, _device1, NUMBER_SERVICE, "connected"] call _fnc_call;
    _tones = (call _fnc_tones) - _tones;
    ["P18", (_tones > 0) isEqualTo _isHeard, format ["dial tone at volume %1 and %2 m | %3 tones, heard: %4", _volume, _distance, _tones, _isHeard]] call _fnc_check;
} forEach [[1, 1.2, false], [3, 1.2, true], [3, 9, false]];
private _own = { (_x select 0) isEqualTo _player1 } count (([_player1, _device1] call _fnc_phone) getOrDefault ["dialTones", []]);
["P18", _own == 0, format ["caller doesn't get their own tone twice | %1", _own]] call _fnc_check;
[_player2, "goTo", [_position vectorAdd [0, 2.5, 0]]] call _fnc_ask;

// ---------------------------------------------------------------- P08 ringing in a vehicle
if !( "skipVehicle" in mptest_options ) then {
    private _board = [_player2, "board", [mptest_car, "cargo", 1]] call _fnc_ask;
    ["P08", _board isEqualTo [true, 1], format ["client 2 alone in the vehicle | %1", _board]] call _fnc_check;
    ["P08", "called one is in a vehicle", _player1, _device1, _player2, _device2, [0, 1]] call _fnc_callPhone;

    _board = [_player1, "board", [mptest_car, "driver", 2]] call _fnc_ask;
    // the machine of the called one decides who hears it
    private _board2 = [_player2, "board", [mptest_car, "cargo", 2]] call _fnc_ask;
    ["P08", _board isEqualTo [true, 2] && { _board2 isEqualTo [true, 2] }, format ["both in the vehicle | %1, %2", _board, _board2]] call _fnc_check;
    ["P08", "both are in the vehicle", _player1, _device1, _player2, _device2, [1, 1]] call _fnc_callPhone;

    private _out = [_player1, _player2] apply { [_x, "leave"] call _fnc_ask };
    ["P08", _out isEqualTo [[true], [true]], format ["both left the vehicle | %1", _out]] call _fnc_check;
};

// ---------------------------------------------------------------- P10 the phone of the AI unit
private _missed = [_player1, _player2] apply { ([_x] call _fnc_state) getOrDefault ["missed", -1] };
["P10", "client 1 calls the AI unit", _player1, _device1, NUMBER_AI, "busy"] call _fnc_call;
uiSleep 1;
private _missedAfter = [_player1, _player2] apply { ([_x] call _fnc_state) getOrDefault ["missed", -2] };
["P10", _missed isEqualTo _missedAfter, format ["no missed call for the players | %1 before, %2 after", _missed, _missedAfter]] call _fnc_check;

// ---------------------------------------------------------------- P09 cellphone IED
if !( "skipExplosive" in mptest_options ) then {
    // 150 m away from everybody. The vehicle next to it shows that it exploded and wasn't only deleted
    private _explosive = createVehicle ["IEDLandSmall_Remote_Ammo", [1704, 5330, 0], [], 0, "CAN_COLLIDE"];
    private _target = createVehicle ["B_Quadbike_01_F", [1706, 5330, 0], [], 0, "CAN_COLLIDE"];
    private _codes = keys ace_explosives_cellphoneIEDs;
    private _armed = [_player1, "arm", [_explosive]] call _fnc_ask;
    ["P09", _armed isEqualTo [true, false], format ["phone of client 1 is a detonator, without a cellphone | %1", _armed]] call _fnc_check;
    [{ count ace_explosives_cellphoneIEDs > count _codes }, 10] call _fnc_waitFor;
    private _code = ((keys ace_explosives_cellphoneIEDs) - _codes) param [0, ""];
    uiSleep 1;
    ["P09", _code != "" && { !isNull _explosive } && { damage _target == 0 }, format ["IED is armed | code '%1', %2, damage next to it %3", _code, _explosive, damage _target]] call _fnc_check;
    private _known = [_player1, "explosive", [_code]] call _fnc_ask;
    ["P09", _known isEqualTo [true, true, true], format ["client 1 knows it | code, object, speed dial: %1", _known]] call _fnc_check;
    ["P09", format ["client 2 knows it | code, object, speed dial: %1", [_player2, "explosive", [_code]] call _fnc_ask]] call _fnc_info;

    ["P09", "client 1 dials the IED", _player1, _device1, _code, "ended", 45] call _fnc_call;
    private _exploded = [{ isNull _explosive && { damage _target > 0 } }, 10] call _fnc_waitFor;
    ["P09", _exploded, format ["exploded | object %1, damage next to it %2", _explosive, damage _target]] call _fnc_check;
};

// ---------------------------------------------------------------- P19 contact of the mission for everybody who joins
{
    _x params ["_name", "_unit", "_device"];
    private _contacts = ([_unit, _device] call _fnc_phone) getOrDefault ["contacts", []];
    ["P19", { _x isEqualTo ["Zentrale", "5550111"] } count _contacts == 1, format ["contact reaches %1 once | %2", _name, _contacts]] call _fnc_check;
} forEach [["client 1", _player1, _device1], ["client 2", _player2, _device2]];

// ---------------------------------------------------------------- P20 phone in an object
private _object1 = [_player1, "object", [mptest_object]] call _fnc_ask;
private _object2 = [_player2, "object", [mptest_object]] call _fnc_ask;
["P20", _object1 isEqualTo [1, true] && { _object2 isEqualTo [1, true] }, format ["both can take it, one action each | %1, %2", _object1, _object2]] call _fnc_check;
private _deviceFound = (zrn_phone_sims getOrDefault ["55550301", createHashMap]) getOrDefault ["device", "?"];
private _took = [_player2, "takeObject", [mptest_object, _deviceFound]] call _fnc_ask;
private _tookLate = [_player1, "takeObject", [mptest_object, _deviceFound, 3]] call _fnc_ask;
["P20", _took isEqualTo [true] && { _tookLate isEqualTo [false] }, format ["only the first one gets it | client 2 %1, client 1 %2", _took, _tookLate]] call _fnc_check;
["P20", mptest_found isEqualTo [[_player2, "55550301", mptest_object, "mptest"]], format ["code ran once on the server | %1", mptest_found]] call _fnc_check;
private _phoneFound = [_player2, _deviceFound] call _fnc_phone;
["P20", (_phoneFound getOrDefault ["number", ""]) isEqualTo "55550301", format ["client 2 knows its number | %1", _phoneFound getOrDefault ["number", ""]]] call _fnc_check;
_object1 = [_player1, "object", [mptest_object]] call _fnc_ask;
["P20", (_object1 param [1, true]) isEqualTo false, format ["nothing left for client 1 | %1", _object1]] call _fnc_check;
[_player2, "remove", [_deviceFound]] call _fnc_ask;

// ---------------------------------------------------------------- P21 the mission calls both at once
private _fnc_talk = { mptest_talks pushBack [_this, isServer] };
private _fnc_end = { mptest_ends pushBack _this };
private _calls = [[_number1, NUMBER_CLIENT2], "Boris", "", "Hallo", _fnc_talk, "mptest", 1, 1, _fnc_end] call zrn_phone_fnc_callPhone;
private _answer1 = [_player1, "answer", [_device1, "select"]] call _fnc_ask;
private _answer2 = [_player2, "answer", [_device2, "clear"]] call _fnc_ask;
uiSleep 1;
["P21", _calls == 2 && { _answer1 isEqualTo ["Boris", "talking", "Hallo"] }, format ["client 1 answers | %1 calls, %2", _calls, _answer1]] call _fnc_check;
["P21", (_answer2 param [0, ""]) isEqualTo "Boris" && { (_answer2 param [1, "talking"]) isNotEqualTo "talking" }, format ["client 2 declines | %1", _answer2]] call _fnc_check;
["P21", mptest_talks isEqualTo [[[_player1, _number1, "Boris", "mptest"], true]], format ["code ran once, for client 1 | %1", mptest_talks]] call _fnc_check;
["P21", mptest_ends isEqualTo [[_player2, NUMBER_CLIENT2, "Boris", "mptest", "missed"]], format ["declined call is over | %1", mptest_ends]] call _fnc_check;
["P21", keys zrn_phone_conversations isEqualTo [_number1] && { count zrn_phone_calls == 0 }, format ["only client 1 is talking | %1, calls %2", keys zrn_phone_conversations, count zrn_phone_calls]] call _fnc_check;
["P21", "client 2 calls client 1 meanwhile", _player2, _device2, _number1, "busy"] call _fnc_call;
private _hungUp = [_player1, "endTalk"] call _fnc_ask;
uiSleep 1;
["P21", _hungUp isEqualTo [true] && { (mptest_ends param [1, []]) isEqualTo [_player1, _number1, "Boris", "mptest", "ended"] } && { count zrn_phone_conversations == 0 }, format ["client 1 hangs up | %1, %2", _hungUp, mptest_ends]] call _fnc_check;

// ---------------------------------------------------------------- P22 area without reception
private _areaCenter = _position vectorAdd [0, 40, 0];
[_player2, "goTo", [_areaCenter]] call _fnc_ask;
private _area = [[_areaCenter, 5, 5, 0, false], 0] call zrn_phone_fnc_addReceptionArea;
uiSleep 2;
_bars = [[_player2, _device2], [_player1, _device1]] apply { (_x call _fnc_phone) getOrDefault ["reception", -1] };
["P22", _bars isEqualTo [0, 5], format ["only client 2 has no reception | %1", _bars]] call _fnc_check;
["P22", "client 1 calls into the area", _player1, _device1, NUMBER_CLIENT2, "unreachable"] call _fnc_call;
["P22", "client 2 calls out of the area", _player2, _device2, NUMBER_SERVICE, "no_network"] call _fnc_call;
[NUMBER_CLIENT2, "Funkloch", "HQ"] call zrn_phone_fnc_sendMessage;
uiSleep 5;
["P22", ([NUMBER_CLIENT2] call _fnc_pending) isEqualTo ["Funkloch"], format ["message waits | %1", [NUMBER_CLIENT2] call _fnc_pending]] call _fnc_check;
[_player2, "goTo", [_position vectorAdd [0, 2.5, 0]]] call _fnc_ask;
[{ !(NUMBER_CLIENT2 in zrn_phone_pending) }, 12] call _fnc_waitFor;
uiSleep 1;
_phone2 = [_player2, _device2] call _fnc_phone;
["P22", (_phone2 getOrDefault ["reception", -1]) == 5 && { ((_phone2 getOrDefault ["messages", []]) param [0, []]) isEqualTo ["HQ", "Funkloch", 2] }, format ["arrives after leaving the area | %1, %2", _phone2 getOrDefault ["reception", -1], _phone2 getOrDefault ["messages", []]]] call _fnc_check;
[_area] call zrn_phone_fnc_removeReceptionArea;

// ---------------------------------------------------------------- P23 contacts on the card
private _fnc_saved = { ([_number1, "contacts", []] call _fnc_sim) select { (_x select 1) isEqualTo "5550122" } };
private _card = [_player1, "contact", [_device1, "Karte", "5550122"]] call _fnc_ask;
uiSleep 0.5;
["P23", _card isEqualTo [false, 0] && { (call _fnc_saved) isEqualTo [["Karte", "5550122", false]] }, format ["new contact is only on the phone | %1, %2", _card, call _fnc_saved]] call _fnc_check;
_card = [_player1, "contact", [_device1, "Karte", "5550122", true]] call _fnc_ask;
uiSleep 0.5;
["P23", _card isEqualTo [true, 1] && { (call _fnc_saved) isEqualTo [["Karte", "5550122", false], ["Karte", "5550122", true]] }, format ["stored on the card | %1, %2", _card, call _fnc_saved]] call _fnc_check;

// ---------------------------------------------------------------- P11 client 1 dies during a call and respawns
if !( "skipRespawn" in mptest_options ) then {
    private _serviceCalls = count mptest_service;
    private _events = count mptest_called;
    private _corpse = _player1;
    private _die = [_player1, "dieCalling", [_device1, NUMBER_SERVICE]] call _fnc_ask;
    ["P11", _die isEqualTo ["calling", true, true], format ["dies during a call | state, dead, phone closed: %1", _die]] call _fnc_check;
    uiSleep 4;
    ["P11", count mptest_service == _serviceCalls && { count mptest_called == _events } && { count zrn_phone_calls == 0 }, format ["call of a dead caller has no effect | code %1, events %2, calls %3", mptest_service select [_serviceCalls], mptest_called select [_events], count zrn_phone_calls]] call _fnc_check;

    // a new unit with the same owner. The mission gives it a neutral phone (onPlayerRespawn.sqf)
    private _fnc_respawned = { (call _fnc_players) select { alive _x && { _x isNotEqualTo _corpse } && { owner _x == _owner1 } } };
    private _isBack = [{ (call _fnc_respawned) isNotEqualTo [] }, 40] call _fnc_waitFor;
    ["P11", _isBack, format ["client 1 respawned | %1", call _fnc_respawned]] call _fnc_check;
    if ( _isBack ) then {
        _player1 = (call _fnc_respawned) select 0;
        [{ ([_player1] call _fnc_phones) findIf { "ZRN_Phone_" in _x } != -1 }, 20] call _fnc_waitFor;
        uiSleep 1;
        _state1 = [_player1] call _fnc_state;
        ["P11", count ([_player1] call _fnc_phones) == 1 && { !(_device1 in ([_player1] call _fnc_phones)) } && { ((_state1 getOrDefault ["numbers", []]) apply { _x select 1 }) isEqualTo [_number1] }, format ["new phone with the same number after the respawn | client %1, server %2, corpse %3", _state1 getOrDefault ["numbers", []], [_player1] call _fnc_phones, [_corpse] call _fnc_phones]] call _fnc_check;
        ["P11", ([_corpse] call _fnc_phones) isEqualTo [_device1] && { _device1 in zrn_phone_blockedDevices } && { !(_device1 in zrn_phone_deviceNumbers) }, format ["phone of the corpse is blocked | %1", [_corpse] call _fnc_phones]] call _fnc_check;
        _device1 = ([_player1] call _fnc_phones) param [0, ""];
        private _contacts = (([_player1, _device1] call _fnc_phone) getOrDefault ["contacts", []]) select { (_x select 1) in ["5550111", "5550122"] };
        ["P23", count _contacts == 2, format ["contacts are still there after the respawn, once each | %1", _contacts]] call _fnc_check;
        ["P11", "client 2 calls the respawned client 1", _player2, _device2, _player1, _device1] call _fnc_callPhone;
    };
};

// ---------------------------------------------------------------- P12 client 2 leaves
// card first, the respawned client 1 is the same player
_card = [_player1, "contact", [_device1, "Karte", "5550122", false]] call _fnc_ask;
uiSleep 0.5;
["P23", _card isEqualTo [false, 0] && { (call _fnc_saved) isEqualTo [["Karte", "5550122", false]] }, format ["removed from the card, still on the phone | %1, %2", _card, call _fnc_saved]] call _fnc_check;

// the connection is lost during a conversation
mptest_ends = [];
[NUMBER_CLIENT2, "Boris", "", "Hallo", _fnc_talk, "mptest", 1, 1, _fnc_end] call zrn_phone_fnc_callPhone;
_answer2 = [_player2, "answer", [_device2, "call"]] call _fnc_ask;
["P21", (_answer2 param [1, ""]) isEqualTo "talking", format ["client 2 answers with the call key | %1", _answer2]] call _fnc_check;
"STOP client2" call _fnc_runner;
private _left = [{ count (call _fnc_players) < 2 }, 90] call _fnc_waitFor;
["E01", _left, format ["client 2 has left | %1 players", count (call _fnc_players)]] call _fnc_check;
uiSleep 2;
["P21", count zrn_phone_conversations == 0 && { (mptest_ends apply { _x select [1, 4] }) isEqualTo [[NUMBER_CLIENT2, "Boris", "mptest", "ended"]] }, format ["conversation ends when client 2 leaves | %1, %2", keys zrn_phone_conversations, mptest_ends]] call _fnc_check;
["P12", NUMBER_CLIENT2 in zrn_phone_sims && { (zrn_phone_deviceNumbers getOrDefault [_device2, ""]) isEqualTo NUMBER_CLIENT2 }, format ["server keeps the number | %1", keys zrn_phone_sims]] call _fnc_check;
_state1 = [_player1] call _fnc_state;
private _logBefore = +([NUMBER_CLIENT2, "log", []] call _fnc_sim);
["P12", "call to the player who left", _player1, _device1, NUMBER_CLIENT2, "unreachable"] call _fnc_call;
["P12", ([NUMBER_CLIENT2, "log", []] call _fnc_sim) isEqualTo _logBefore, format ["phone doesn't get to know about the call | %1", [NUMBER_CLIENT2, "log", []] call _fnc_sim]] call _fnc_check;
uiSleep 1;
private _stateEnd = [_player1] call _fnc_state;
["P12", (_stateEnd getOrDefault ["missed", -1]) isEqualTo (_state1 getOrDefault ["missed", -2]), format ["nothing for client 1 | %1 missed calls", _stateEnd getOrDefault ["missed", -1]]] call _fnc_check;
[NUMBER_CLIENT2, "bis morgen", "HQ"] call zrn_phone_fnc_sendMessage;
uiSleep 5;
["P12", ([NUMBER_CLIENT2] call _fnc_pending) isEqualTo ["bis morgen"], format ["message for the player who left waits | %1", [NUMBER_CLIENT2] call _fnc_pending]] call _fnc_check;
["P12", count zrn_phone_transmissions == 0, format ["no transmission is left | %1", keys zrn_phone_transmissions]] call _fnc_check;
["P12", "script number still works", _player1, _device1, NUMBER_SERVICE, "connected"] call _fnc_call;

// the API events belong to the server
["P03", (_stateEnd getOrDefault ["apiEvents", []]) isEqualTo [0, 0], format ["API events not on a client | ready and called on client 1: %1, server: %2", _stateEnd getOrDefault ["apiEvents", []], [count mptest_ready, count mptest_called]]] call _fnc_check;

"DONE" call _fnc_runner;
