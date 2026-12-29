/*
* Author: Zorn
* One step of the scenario on a client (scheduled), called by mptest_fnc_scenario on the server.
* Sends the result back as the missionNamespace variable named in argument 0, always an array that isn't empty.
* Every step has its own time limit, shorter than the one of the server.
*
* Arguments:
* 0: Name of the answer variable <STRING>
* 1: Action <STRING>
* 2: Arguments of the action <ARRAY>
*
* Return Value:
* None
*
* Public: No
*/

#define PHONE_DISPLAY (uiNamespace getVariable ["zrn_phone_display", displayNull])
// the two lines of the screen
#define PHONE_TITLE (ctrlText (PHONE_DISPLAY displayCtrl 10))
#define PHONE_LINE (ctrlText (PHONE_DISPLAY displayCtrl 12))

params [ ["_key", "", [""]], ["_action", "", [""]], ["_arguments", [], [[]]] ];

if ( !hasInterface || { !canSuspend } ) exitWith {};

private _fnc_phones = { (items player) select { "ZRN_Phone" in _x } };

// ACE Phone's functions are made for the unscheduled environment
private _fnc_press = {
    params ["_phoneKey"];
    isNil { [_phoneKey] call zrn_phone_fnc_pressKey; [_phoneKey] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey };
};

private _fnc_open = {
    params ["_device"];
    isNil {
        mptest_ownPhone = true;
        [_device] call zrn_phone_fnc_openPhone;

        // the scenario presses the keys by script. Real input is only written to the log, it would disturb the test
        private _display = PHONE_DISPLAY;
        _display displayRemoveAllEventHandlers "KeyDown";
        _display displayAddEventHandler ["KeyDown", {
            // a key that is held down is only logged once
            if ( missionNamespace getVariable ["mptest_lastKey", -1] == _this select 1 ) exitWith { true };
            mptest_lastKey = _this select 1;
            ["E01", "INFO", format ["real input | blocked keyboard key %1, phone was %2", _this select 1, zrn_phone_state]] call mptest_fnc_log;
            true
        }];
        {
            _x ctrlRemoveAllEventHandlers "MouseButtonDown";
            _x ctrlRemoveAllEventHandlers "MouseButtonDblClick";
            _x ctrlAddEventHandler ["MouseButtonDown", {
                ["E01", "INFO", format ["real input | blocked mouse click on control %1, phone was %2", ctrlIDC (_this select 0), zrn_phone_state]] call mptest_fnc_log;
            }];
        } forEach (allControls _display);
    };
    [{ !isNull PHONE_DISPLAY }, 5] call autotest_fnc_waitFor
};

private _fnc_close = {
    isNil { PHONE_DISPLAY closeDisplay 0 };
    [{ isNull PHONE_DISPLAY }, 3] call autotest_fnc_waitFor
};

private _result = switch ( _action ) do {

    // [start checks done, joined in progress, fps, player is local]
    case "ready": {
        [{ missionNamespace getVariable ["mptest_checksDone", false] }, 60] call autotest_fnc_waitFor;
        player allowDamage false;

        // a phone that somebody opened by hand is closed again
        if ( isNil "mptest_phoneGuard" ) then {
            mptest_ownPhone = false;
            mptest_phoneGuard = [] spawn {
                while { true } do {
                    isNil {
                        if ( isNull PHONE_DISPLAY ) then {
                            mptest_ownPhone = false;
                        } else {
                            if ( !mptest_ownPhone ) then {
                                ["E01", "INFO", "real input | closed a phone that was opened by hand"] call mptest_fnc_log;
                                PHONE_DISPLAY closeDisplay 0;
                            };
                        };
                    };
                    uiSleep 0.05;
                };
            };
        };

        // records every ringtone that plays on this machine, also those started by others. The clients run with -noSound:
        // it isn't known whether sounds have an ID then, mptest_soundIDs tells
        if ( isNil "mptest_soundLoop" ) then {
            mptest_soundLoop = [] spawn {
                private _files = zrn_phone_ringtones apply { toLower getText (configFile >> "ZRN_Phone_Ringtones" >> _x >> "sound") };
                _files pushBack "phone\data\sounds\message.wss";
                private _known = [];
                while { true } do {
                    private _playing = soundParams (-1);
                    _known = _known arrayIntersect _playing;
                    {
                        private _path = toLower ((soundParams _x) param [0, ""]);
                        if ( _path isNotEqualTo "" ) then {
                            mptest_soundIDs = true;
                            _known pushBack _x;
                            if ( _files findIf { _x in _path } != -1 ) then { mptest_rings pushBack [_path, round serverTime] };
                        };
                    } forEach (_playing - _known);
                    uiSleep 0.1;
                };
            };
        };

        [missionNamespace getVariable ["mptest_checksDone", false], didJIP, round diag_fps, local player]
    };

    // everything this client knows about its phones. [number of missed calls to wait for]
    case "state": {
        _arguments params [["_minMissed", 0]];
        [{ count mptest_missed >= _this }, 5, _minMissed] call autotest_fnc_waitFor;
        [
            ["phones", call _fnc_phones],
            ["numbers", (keys zrn_phone_carried) apply { [_x, (zrn_phone_carried get _x) select 0] }],
            ["unread", (keys zrn_phone_unread) apply { [_x, count (zrn_phone_unread get _x)] }],
            ["missed", count mptest_missed],
            ["lastMissed", if ( mptest_missed isEqualTo [] ) then { [] } else { mptest_missed select -1 }],
            ["ringUI", count mptest_ringUI],
            ["starts", +mptest_ringStarts],
            ["stops", +mptest_ringStops],
            ["ringingNow", count (keys zrn_phone_ringing)],
            ["rings", +mptest_rings],
            ["soundIDs", mptest_soundIDs],
            ["alert", zrn_phone_alertSettings],
            ["apiEvents", [count mptest_ready, count mptest_called]]
        ]
    };

    // phones of other units as this client sees them. [units]
    case "see": {
        _arguments params ["_units"];
        [_units apply { (items _x) select { "ZRN_Phone" in _x } }]
    };

    // [number of neutral phones] -> [all swapped, before, after, seconds]
    case "add": {
        _arguments params [["_count", 1]];
        private _before = call _fnc_phones;
        private _start = diag_tickTime;
        isNil { for "_i" from 1 to _count do { player addItem "ZRN_Phone" } };
        private _ok = [{
            private _phones = (items player) select { "ZRN_Phone" in _x };
            count _phones == _this && { _phones findIf { !(_x in zrn_phone_carried) } == -1 }
        }, 20, count _before + _count] call autotest_fnc_waitFor;
        [_ok, _before, call _fnc_phones, (round ((diag_tickTime - _start) * 10)) / 10]
    };

    // [class] -> [gone and forgotten, phones left]
    case "remove": {
        _arguments params ["_device"];
        player removeItem _device;
        private _ok = [{ !(_this in items player) && { !(_this in zrn_phone_carried) } }, 10, _device] call autotest_fnc_waitFor;
        [_ok, call _fnc_phones]
    };

    // the phone of somebody else. [class] -> [ready, phones]
    case "take": {
        _arguments params ["_device"];
        player addItem _device;
        private _ok = [{ _this in zrn_phone_carried }, 15, _device] call autotest_fnc_waitFor;
        [_ok, call _fnc_phones]
    };

    // [class, number, time limit] -> [opened, typed, result, [[state, seconds], ...], text on the screen]
    case "call": {
        _arguments params ["_device", "_number", ["_limit", 12]];
        private _opened = [_device] call _fnc_open;
        if ( _opened ) then {
            { [_x] call _fnc_press } forEach (_number splitString "");
            private _typed = zrn_phone_input;
            private _start = diag_tickTime;
            private _course = [];
            ["call"] call _fnc_press;
            waitUntil {
                uiSleep 0.05;
                private _state = zrn_phone_state;
                if ( _course isEqualTo [] || { (_course select -1 select 0) isNotEqualTo _state } ) then {
                    _course pushBack [_state, (round ((diag_tickTime - _start) * 10)) / 10];
                };
                _state isEqualTo "result" || { isNull PHONE_DISPLAY } || { diag_tickTime - _start > _limit }
            };
            private _callResult = "none";
            if ( zrn_phone_state isEqualTo "result" ) then {
                {
                    _x params ["_name", "_text"];
                    if ( zrn_phone_result isEqualTo localize _text ) exitWith { _callResult = _name };
                } forEach [
                    ["connected", "STR_ZRN_Phone_Connected"],
                    ["busy", "STR_ZRN_Phone_Busy"],
                    ["unavailable", "STR_ZRN_Phone_Unavailable"],
                    ["unreachable", "STR_ZRN_Phone_Unreachable"],
                    ["ended", "STR_ZRN_Phone_CallEnded"],
                    ["no_network", "STR_ZRN_Phone_NoNetwork"],
                    ["no_answer", "STR_ZRN_Phone_NoAnswer"]
                ];
            };
            private _line1 = PHONE_LINE;
            call _fnc_close;
            [true, _typed, _callResult, _course, _line1]
        } else {
            [false, "", "not opened", [], ""]
        }
    };

    // what the player sees after a missed call. [class, number of missed calls, number of the caller]
    // -> [opened, missed calls and caller shown, caller on top of the list, nothing unread any more, raw texts]
    case "look": {
        _arguments params ["_device", "_count", "_caller"];
        private _opened = [_device] call _fnc_open;
        uiSleep 0.3;
        private _texts = [PHONE_TITLE, trim PHONE_LINE]; // Symbols need some space
        ["down"] call _fnc_press;
        _texts append [trim ctrlText (PHONE_DISPLAY displayCtrl 30), ctrlText (PHONE_DISPLAY displayCtrl 15)]; // First row and details
        private _unread = count (zrn_phone_unread getOrDefault [_device, []]);
        call _fnc_close;
        private _shown = _caller call zrn_phone_fnc_formatNumber;
        [
            _opened,
            (_texts select [0, 2]) isEqualTo [format ["%1: %2", localize "STR_ZRN_Phone_Missed", _count], _shown],
            (_texts select 2) isEqualTo _shown,
            _unread == 0,
            _texts
        ]
    };

    // [vehicle, "driver"/"cargo", players that have to be in it] -> [in the vehicle, players in it]
    case "board": {
        _arguments params ["_vehicle", "_seat", "_players"];
        if ( objectParent player isNotEqualTo _vehicle ) then {
            if ( _seat isEqualTo "driver" ) then { player moveInDriver _vehicle } else { player moveInCargo _vehicle };
        };
        [{
            params ["_vehicle", "_players"];
            objectParent player isEqualTo _vehicle && { { isPlayer _x } count crew _vehicle >= _players }
        }, 10, [_vehicle, _players]] call autotest_fnc_waitFor;
        [objectParent player isEqualTo _vehicle, { isPlayer _x } count crew _vehicle]
    };

    case "leave": {
        moveOut player;
        [[{ isNull objectParent player }, 10] call autotest_fnc_waitFor]
    };

    // connects an explosive with the phone, like ACE Explosives does after placing it. [explosive] -> [phone is a detonator, has a cellphone]
    case "arm": {
        _arguments params ["_explosive"];
        [{ !isNull _this }, 10, _explosive] call autotest_fnc_waitFor;
        private _isDetonator = "ACE_Cellphone" in (player call ace_explosives_fnc_getDetonators);
        isNil { [player, _explosive, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED };
        [_isDetonator, "ACE_Cellphone" in (items player)]
    };

    // what this client knows about an explosive. [code] -> [known, object exists here, in the speed dial]
    case "explosive": {
        _arguments params ["_code"];
        [{ _this in ace_explosives_cellphoneIEDs }, 10, _code] call autotest_fnc_waitFor;
        private _object = (ace_explosives_cellphoneIEDs getOrDefault [_code, [objNull]]) select 0;
        private _speedDial = (player getVariable ["ace_explosives_speedDial", []]) apply { _x select 1 };
        [_code in ace_explosives_cellphoneIEDs, !isNull _object, _code in _speedDial]
    };

    // hangs up after a second. [class, number] -> [state during the call, state after it]
    case "hangUp": {
        _arguments params ["_device", "_number"];
        [_device] call _fnc_open;
        { [_x] call _fnc_press } forEach (_number splitString "");
        ["call"] call _fnc_press;
        uiSleep 1;
        private _state = zrn_phone_state;
        ["end"] call _fnc_press;
        private _after = zrn_phone_state;
        call _fnc_close;
        [_state, _after]
    };

    // the player dies while a call is running. [class, number] -> [state of the phone before, dead, display closed]
    case "dieCalling": {
        _arguments params ["_device", "_number"];
        [_device] call _fnc_open;
        { [_x] call _fnc_press } forEach (_number splitString "");
        ["call"] call _fnc_press;
        uiSleep 1;
        private _state = zrn_phone_state;
        private _unit = player;
        _unit allowDamage true;
        _unit setDamage 1;
        private _dead = [{ !alive _this }, 3, _unit] call autotest_fnc_waitFor;
        // the scenario needs the respawn, but this doesn't count as a pass
        if ( !_dead ) then { forceRespawn _unit };
        private _closed = [{ isNull PHONE_DISPLAY }, 2] call autotest_fnc_waitFor;
        [_state, _dead, _closed]
    };

    // one phone as this client knows it. [class] -> [[name, value], ...], messages are [other side, text, type], newest first
    case "phone": {
        _arguments params ["_device"];
        (zrn_phone_carried getOrDefault [_device, []]) params [["_number", ""], ["_log", []], ["_messages", []], ["_contacts", []], ["_isOwn", false], ["_isOn", "?"], ["_reception", -1]];
        [
            ["number", _number], ["log", _log apply { _x select [0, 2] }],
            ["messages", _messages apply { [_x select 1, _x select 2, _x select 4] }],
            ["contacts", _contacts], ["isOn", _isOn], ["reception", _reception],
            ["events", +mptest_messages], ["delivered", +mptest_delivered], ["power", +mptest_power], ["dialTones", +mptest_dialTones],
            ["api", [count mptest_transmitting, count mptest_messaged]]
        ]
    };

    // sends a message with the send key. [class, number, text] -> [sending, result on the screen]
    case "write": {
        _arguments params ["_device", "_number", "_text"];
        [_device] call _fnc_open;
        isNil {
            [_number] call zrn_phone_fnc_writeMessage;
            zrn_phone_text append toArray _text;
        };
        ["select"] call _fnc_press;
        private _state = zrn_phone_state;
        [{ zrn_phone_state isEqualTo "result" }, 6] call autotest_fnc_waitFor;
        private _shown = ["other", "sent"] select (zrn_phone_result isEqualTo localize "STR_ZRN_Phone_MessageSent");
        call _fnc_close;
        [_state, _shown]
    };

    // opens the newest unread message through the menu. [class] -> [state, text of the message]
    case "read": {
        _arguments params ["_device"];
        [_device] call _fnc_open;
        ["select"] call _fnc_press;
        ["down"] call _fnc_press;
        ["select"] call _fnc_press;
        ["select"] call _fnc_press;
        private _state = zrn_phone_state;
        private _text = (zrn_phone_lines param [0, []]);
        if ( _text isEqualType [] ) then { _text = toString _text };
        call _fnc_close;
        [_state, _text]
    };

    // holds the end key like a player. [class] -> [on before, on after, state of the display]
    case "holdEnd": {
        _arguments params ["_device"];
        [_device] call _fnc_open;
        private _before = (zrn_phone_carried get _device) select 5;
        isNil { ["end"] call zrn_phone_fnc_pressKey; ["end"] call zrn_phone_fnc_holdKey };
        [{ ((zrn_phone_carried get (_this select 0)) select 5) isNotEqualTo (_this select 1) }, 5, [_device, _before]] call autotest_fnc_waitFor;
        isNil { [] call zrn_phone_fnc_releaseKey };
        private _after = (zrn_phone_carried get _device) select 5;
        private _state = zrn_phone_state;
        call _fnc_close;
        [_before, _after, _state]
    };

    // [volume] -> [volume before]
    case "volume": {
        _arguments params ["_volume"];
        private _before = zrn_phone_alertSettings select 1;
        zrn_phone_alertSettings = [zrn_phone_alertSettings select 0, _volume];
        [_before]
    };

    // [position ASL]
    case "goTo": {
        _arguments params ["_position"];
        player setPosASL _position;
        uiSleep 0.5;
        [true]
    };

    // [object] -> [number of actions to take the phone, phone is there]
    case "object": {
        _arguments params ["_object"];
        private _actions = (_object getVariable ["ace_interact_menu_actions", []]) select { ((_x select 0) select 0) isEqualTo "zrn_phone_take" };
        [count _actions, _object getVariable ["zrn_phone_hasPhone", false]]
    };

    // same event as the action. [object, class, time limit] -> [has the phone]
    case "takeObject": {
        _arguments params ["_object", "_device", ["_limit", 10]];
        ["zrn_phone_takePhone", [player, _object]] call CBA_fnc_serverEvent;
        [[{ _this in zrn_phone_carried }, _limit, _device] call autotest_fnc_waitFor]
    };

    // waits for a call of the mission and presses a key, the phone stays open. [class, key] -> [caller, state after it, text]
    case "answer": {
        _arguments params ["_device", "_phoneKey"];
        [{ _this in zrn_phone_incoming }, 10, _device] call autotest_fnc_waitFor;
        private _caller = (zrn_phone_incoming getOrDefault [_device, [""]]) select 0;
        [_device] call _fnc_open;
        [_phoneKey] call _fnc_press;
        [{ !(_this in zrn_phone_incoming) }, 3, _device] call autotest_fnc_waitFor;
        [{ zrn_phone_state isEqualTo "talking" }, 2] call autotest_fnc_waitFor;
        private _state = zrn_phone_state;
        private _lines = if ( zrn_phone_conversation isEqualTo [] ) then { [] } else { zrn_phone_conversation select 5 };
        if ( _state isNotEqualTo "talking" ) then { call _fnc_close };
        [_caller, _state, (_lines apply { if ( _x isEqualType [] ) then { toString _x } else { _x } }) joinString " "]
    };

    // room of the silent voice system. [room]
    case "room": {
        _arguments params ["_room"];
        mptest_room = _room;
        [{ (zrn_phone_ownVoiceRooms getOrDefault ["mptest_silent", ""]) isEqualTo _this }, 5, _room] call autotest_fnc_waitFor;
        [zrn_phone_ownVoiceRooms getOrDefault ["mptest_silent", ""]]
    };

    // calls and leaves the phone open. [class, number, state to wait for, time limit] -> [state, result]
    case "startCall": {
        _arguments params ["_device", "_number", "_expected", ["_limit", 10]];
        [_device] call _fnc_open;
        { [_x] call _fnc_press } forEach (_number splitString "");
        ["call"] call _fnc_press;
        [{ zrn_phone_state isEqualTo _this }, _limit, _expected] call autotest_fnc_waitFor;
        [zrn_phone_state, zrn_phone_result]
    };

    // [state, other side, events of the voice system, display is open]
    case "talk": {
        [zrn_phone_state, zrn_phone_conversation param [2, ""], +mptest_links, !isNull PHONE_DISPLAY]
    };

    case "close": {
        [call _fnc_close]
    };

    // hangs up -> [conversation is over]
    case "endTalk": {
        ["end"] call _fnc_press;
        private _over = [{ zrn_phone_conversation isEqualTo [] }, 3] call autotest_fnc_waitFor;
        call _fnc_close;
        [_over]
    };

    // [class, name, number, on the card or nothing] -> [is on the card, contacts on the card]
    case "contact": {
        _arguments params ["_device", "_name", "_number", "_onCard"];
        [_device] call _fnc_open;
        isNil {
            if ( isNil "_onCard" ) then {
                [_name, _number] call zrn_phone_fnc_saveContact;
            } else {
                [_name, _number, _onCard] call zrn_phone_fnc_saveContact;
            };
        };
        private _isOnCard = _number call zrn_phone_fnc_isOnCard;
        call _fnc_close;
        [_isOnCard, count zrn_phone_contacts]
    };

    default { [false, "unknown action " + _action] };
};

missionNamespace setVariable [_key, _result, 2];
