#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define PRESS(KEY) [KEY] call zrn_phone_fnc_pressKey; [KEY] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey
#define TYPE(NUM) {PRESS(_x)} forEach (NUM splitString "")
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define CLEAN {player removeItem _x} forEach PHONES; if (PHONES isNotEqualTo []) then {diag_log text format ["[CLEAN] frame %1, still there: %2", diag_frameNo, PHONES]}; player setVariable ["zrn_phone_number", nil, true]; uiSleep 0.5
#define ROWS ([30, 31, 32] apply {TXT(_x)})
#define INVERTED ([30, 31, 32] select {((ctrlBackgroundColor (DISP displayCtrl _x)) select 3) > 0.5})
#define ROW (trim ctrlText (DISP displayCtrl (INVERTED param [0, -1])))
#define LINE (trim TXT(12))
#define DETAIL TXT(15)
#define SHOT(NAME) diag_log text format ["[SHOT] %1", NAME]; uiSleep 2.5

[
    ["Neutral phone gets an identity", {
        player allowDamage false;
        zrn_phone_deliveryTime = 0;
        zrn_phone_pingInterval = 0;
        zrn_phone_explosiveRingsMin = 1;
        zrn_phone_explosiveRingsMax = 1;
        // Must not ring during the tests, the last suite restores it
        if (isNil "at_realAlarm") then {
            at_realAlarm = +(profileNamespace getVariable ["zrn_phone_realAlarm", []]);
            [[]] call zrn_phone_fnc_setRealAlarm;
        };
        // Real keys and clicks would disturb the tests, they are only logged
        if (isNil "at_guard") then {
            // Somebody who types on the PC could switch to the other unit, e.g. while an arsenal is open
            enableTeamSwitch false;
            ["unit", {diag_log text format ["[UNIT] frame %1: %2, phones %3", diag_frameNo, _this select 0, PHONES]}] call CBA_fnc_addPlayerEventHandler;
            // Shows how each phone got into the inventory
            ["zrn_phone_requestDevice", {
                params ["", "_item", "_phones"];
                diag_log text format ["[REQUEST] frame %1: %2 of %3, afterwards %4", diag_frameNo, _item, _phones, PHONES];
            }] call CBA_fnc_addEventHandler;
            // Same for the game itself while no phone is open, except for Escape
            (findDisplay 46) displayRemoveAllEventHandlers "KeyDown"; // Keybinds of CBA
            (findDisplay 46) displayAddEventHandler ["KeyDown", {
                params ["", "_key"];
                if (_key in [1, 56]) exitWith {false};
                diag_log text format ["[INPUT] key %1 blocked in the game", _key];
                true
            }];
            at_guard = [{
                private _display = uiNamespace getVariable ["zrn_phone_display", displayNull];
                if (isNull _display || {_display getVariable ["at_guarded", false]}) exitWith {};
                _display setVariable ["at_guarded", true];
                _display displayRemoveAllEventHandlers "KeyDown";
                _display displayRemoveAllEventHandlers "Char";
                _display displayRemoveAllEventHandlers "MouseButtonUp";
                _display displayAddEventHandler ["KeyDown", {
                    diag_log text format ["[INPUT] key %1 blocked", _this select 1];
                    true
                }];
                {
                    _x ctrlRemoveAllEventHandlers "MouseButtonDown";
                    _x ctrlRemoveAllEventHandlers "MouseButtonDblClick";
                    _x ctrlRemoveAllEventHandlers "MouseButtonUp";
                    _x ctrlAddEventHandler ["MouseButtonDown", {
                        diag_log text format ["[INPUT] click on %1 blocked", ctrlIDC (_this select 0)];
                    }];
                } forEach (allControls _display);
            }, 0] call CBA_fnc_addPerFrameHandler;
        };
        player addItem "ZRN_Phone";
        ["phone is swapped", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        at_p1 = (keys zrn_phone_carried) param [0, ""];
        ["one phone", PHONES, [at_p1]] EQ;
        private _number = [player] call zrn_phone_fnc_getNumber;
        ["8 digits", count _number, 8] EQ;
        ["number is the one from the UID", [getPlayerUID player, _number] call {params ["_u", "_n"]; private _s = zrn_phone_sims; zrn_phone_sims = createHashMap; private _r = [_u] call zrn_phone_fnc_generateNumber; zrn_phone_sims = _s; _r}, _number] EQ;
        ["taken number gives another one", ([getPlayerUID player] call zrn_phone_fnc_generateNumber) != _number] OK;
    }],

    ["Further phones get other numbers", {
        player addItem "ZRN_Phone";
        ["second phone", [{count zrn_phone_carried == 2}, 10] WAIT] OK;
        at_p2 = ((keys zrn_phone_carried) - [at_p1]) param [0, ""];
        ["known", [{count (player call zrn_phone_fnc_getPhones) == 2}, 5] WAIT] OK;
        ["different numbers", (zrn_phone_deviceNumbers get at_p1) != (zrn_phone_deviceNumbers get at_p2)] OK;
        ["an action for each", count (player call zrn_phone_fnc_addPhoneActions), 2] EQ;
        player removeItem at_p2;
        ["forgotten when gone", [{!(at_p2 in zrn_phone_carried)}, 5] WAIT] OK;
    }],

    ["Respawn: same phone again", {
        player removeItem at_p1;
        uiSleep 1;
        player addItem "ZRN_Phone";
        ["personal phone is back", [{at_p1 in (player call zrn_phone_fnc_getPhones)}, 10] WAIT] OK;
        ["only one", PHONES, [at_p1]] EQ;
    }],

    ["Arsenal saves the neutral phone", {
        private _loadout = [getUnitLoadout player] call ace_arsenal_fnc_replaceUniqueItemsLoadout;
        ["no numbered class", !(at_p1 in str _loadout)] OK;
        ["neutral class", "ZRN_Phone" in str _loadout] OK;
    }],

    ["Display, keyboard and tooltips", {
        ["can be opened", player call zrn_phone_fnc_canOpen] OK;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 5] WAIT] OK;
        ["own number shown", LINE, ([player] call zrn_phone_fnc_getNumber) call zrn_phone_fnc_formatNumber] EQ;
        SHOT("idle");
        ["date", TXT(16) select [7], format ["%1 Jun %2", date select 2, date select 0]] EQ;
        skipTime 1.5;
        uiSleep 2;
        ["clock follows the time of the mission", (TXT(16) select [0, 5]) in [[dayTime, "HH:MM"] call BIS_fnc_timeToString, [dayTime - 1 / 60, "HH:MM"] call BIS_fnc_timeToString], TXT(16)] OK;
        skipTime -1.5;
        {[DISP, _x] call zrn_phone_fnc_onKeyDown; zrn_phone_keysDown = []} forEach [0x4C, 0x4C, 0x06, 0x37, 0xB5, 0x48];
        ["num pad, number row, * and #", zrn_phone_input, "555*#8"] EQ;
        [DISP, 0x53] call zrn_phone_fnc_onKeyDown;
        ["delete", zrn_phone_input, "555*#"] EQ;
        [DISP, 0x4F] call zrn_phone_fnc_onKeyDown;
        [DISP, 0x4F] call zrn_phone_fnc_onKeyDown;
        ["holding a digit doesn't repeat", zrn_phone_input, "555*#1"] EQ;
        ["other keys are not blocked", [DISP, 0x01] call zrn_phone_fnc_onKeyDown, false] EQ;
        {[ctrlTooltip (DISP displayCtrl (100 + _x))] call autotest_fnc_log} forEach [2, 10, 11, 12, 13, 14, 15, 16, 17];
        ["tooltip of #", "#" in ctrlTooltip (DISP displayCtrl 111)] OK;
        PRESS("5");
        SHOT("typing");
        PRESS("end");
    }],

    ["Calling a script number", {
        at_call = [];
        ["registered", ["555 0123", {at_call = _this}, {(_this select 3) isEqualTo "gate"}, "gate"] call zrn_phone_fnc_registerNumber] OK;
        ["letters are refused", ["555abc", {}] call zrn_phone_fnc_registerNumber, false] EQ;
        ["number of a phone is refused", [[player] call zrn_phone_fnc_getNumber, {}] call zrn_phone_fnc_registerNumber, false] EQ;
        TYPE("5550123");
        PRESS("call");
        ["calling", zrn_phone_state, "calling"] EQ;
        SHOT("calling");
        ["code executed", [{at_call isNotEqualTo []}, 8] WAIT] OK;
        ["arguments", at_call, [player, [player] call zrn_phone_fnc_getNumber, "5550123", "gate", ""]] EQ;
        ["connected", [{zrn_phone_state == "result"}, 3] WAIT] OK;
        SHOT("connected");

        at_call = [];
        ["5550124", {at_call = [1]}, {false}] call zrn_phone_fnc_registerNumber;
        TYPE("5550124");
        PRESS("call");
        ["refused call ends", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["busy", zrn_phone_result, localize "STR_ZRN_Phone_Busy"] EQ;
        ["code not executed", at_call, []] EQ;
    }],

    ["Hanging up", {
        at_call = [];
        TYPE("5550123");
        PRESS("call");
        uiSleep 1;
        PRESS("end");
        ["idle", zrn_phone_state, "idle"] EQ;
        uiSleep 4;
        ["code not executed", at_call, []] EQ;

        PRESS("clear"); PRESS("end");
        TYPE("5550123");
        PRESS("call");
        closeDialog 0;
        uiSleep 4;
        ["code not executed after putting it away", at_call, []] EQ;
        ["removed", ["5550123"] call zrn_phone_fnc_unregisterNumber] OK;
        ["removed only once", ["5550123"] call zrn_phone_fnc_unregisterNumber, false] EQ;
    }],

    ["Unknown number and missed call", {
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        TYPE("999");
        PRESS("call");
        ["result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["unknown", zrn_phone_result, localize "STR_ZRN_Phone_Unavailable"] EQ;

        // Second phone calls the first one
        player addItem at_p2;
        ["second phone known", [{at_p2 in (player call zrn_phone_fnc_getPhones)}, 8] WAIT] OK;
        isNil {[at_p2] call zrn_phone_fnc_openPhone};
        TYPE((zrn_phone_deviceNumbers get at_p1));
        PRESS("call");
        ["result 2", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["busy", zrn_phone_result, localize "STR_ZRN_Phone_Busy"] EQ;
        ["missed call", [{(count (zrn_phone_unread getOrDefault [at_p1, []])) == 1}, 3] WAIT] OK;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        uiSleep 0.5;
        SHOT("missed");
        [format ["displays with this IDD: %1", {ctrlIDD _x == 88560} count allDisplays]] call autotest_fnc_log;
        [format ["findDisplay is the open one: %1", findDisplay 88560 isEqualTo DISP]] call autotest_fnc_log;
        PRESS("down");
        ["list shows the caller", ROW, (zrn_phone_deviceNumbers get at_p2) call zrn_phone_fnc_formatNumber] EQ;
        SHOT("list");
        ["read", zrn_phone_unread getOrDefault [at_p1, []], []] EQ;
        PRESS("clear");
    }],

    ["Ringtone menu", {
        private _old = +zrn_phone_alertSettings;
        PRESS("select");
        ["menu", zrn_phone_state, "menu"] EQ;
        zrn_phone_alertSettings = ["ZRN_Beep", 3];
        for "_i" from 1 to 3 do {PRESS("down")};
        private _names = zrn_phone_ringtones apply {getText (configFile >> "ZRN_Phone_Ringtones" >> _x >> "displayName")};
        ["current one below the menu", DETAIL, _names select 1] EQ;
        PRESS("select");
        ["list of ringtones", zrn_phone_entries apply {_x select 0}, _names] EQ;
        ["starts with the current one", [zrn_phone_index, TXT(10)], [1, format ["%1 2/%2", localize "STR_ZRN_Phone_Ringtone", count _names]]] EQ;
        {
            private _file = getText (configFile >> "ZRN_Phone_Ringtones" >> _x >> "sound");
            [format ["file of %1", _x], fileExists _file, true] EQ;
            private _last = zrn_phone_sound;
            PRESS("down");
            uiSleep 0.3;
            [format ["preview %1", _forEachIndex], zrn_phone_sound != _last && {soundParams zrn_phone_sound isNotEqualTo []}] OK;
            uiSleep 0.3;
        } forEach zrn_phone_ringtones;
        ["nothing changed yet", zrn_phone_alertSettings, ["ZRN_Beep", 3]] EQ;
        PRESS("down");
        SHOT("ringtone");
        PRESS("clear");
        ["cancelled", [zrn_phone_state, zrn_phone_index, zrn_phone_alertSettings], ["menu", 3, ["ZRN_Beep", 3]]] EQ;
        ["preview stops", [{soundParams zrn_phone_sound isEqualTo []}, 1] WAIT] OK;
        PRESS("select"); PRESS("down"); PRESS("select");
        ["selected", [zrn_phone_state, zrn_phone_index, zrn_phone_alertSettings, DETAIL], ["menu", 3, [zrn_phone_ringtones select 2, 3], _names select 2]] EQ;

        PRESS("down"); PRESS("select");
        ["volumes", zrn_phone_entries apply {_x select 0}, ["5", "4", "3", "2", "1", localize "STR_ZRN_Phone_Volume_Vibrate", localize "STR_ZRN_Phone_Volume_Silent"]] EQ;
        ["starts with the current volume", [zrn_phone_index, ROW], [2, "3"]] EQ;
        private _fnc_bars = {{ctrlShown (DISP displayCtrl (40 + _x))} count [1, 2, 3, 4, 5]};
        private _bars = [];
        for "_i" from 1 to 5 do {
            PRESS("down");
            _bars pushBack (call _fnc_bars);
            uiSleep 0.8;
            if (_i == 3) then {SHOT("vibrate")};
            if (_i == 4) then {SHOT("silent")};
        };
        ["down is quieter and stops at silent", [_bars, ROW], [[2, 1, 0, 0, 0], localize "STR_ZRN_Phone_Volume_Silent"]] EQ;
        _bars = [];
        for "_i" from 1 to 7 do {
            PRESS("up");
            _bars pushBack (call _fnc_bars);
            uiSleep 0.3;
        };
        ["up is louder and stops at the loudest", [_bars, ROW], [[0, 1, 2, 3, 4, 5, 5], "5"]] EQ;
        ["volume is not changed yet", zrn_phone_alertSettings select 1, 3] EQ;
        PRESS("down"); PRESS("end");
        ["hanging up cancels", [zrn_phone_state, zrn_phone_alertSettings select 1, call _fnc_bars], ["idle", 3, 3]] EQ;
        PRESS("select"); PRESS("up"); PRESS("up"); PRESS("select"); PRESS("up"); PRESS("select");
        ["volume selected", [zrn_phone_state, zrn_phone_index, zrn_phone_alertSettings select 1, DETAIL], ["menu", 4, 4, "4/5"]] EQ;
        ["saved", profileNamespace getVariable "zrn_phone_alertSettings", zrn_phone_alertSettings] EQ;
        PRESS("down"); PRESS("down");
        ["six menu items", zrn_phone_index, 0] EQ;
        {
            zrn_phone_alertSettings set [1, _x];
            [false, false] call zrn_phone_fnc_playAlert;
            uiSleep 1;
        } forEach [-1, 0, 5];
        zrn_phone_alertSettings = _old;
        profileNamespace setVariable ["zrn_phone_alertSettings", _old];
        [false, false] call zrn_phone_fnc_playAlert;
        closeDialog 0;
    }],

    ["Explosives", {
        ["phone counts as cellphone", player call ace_explosives_fnc_getDetonators, ["ACE_Cellphone"]] EQ;
        private _explosive = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, 60, 0]);
        [player, _explosive, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED;
        ["code", [{count ace_explosives_cellphoneIEDs > 0}, 5] WAIT] OK;
        private _code = (keys ace_explosives_cellphoneIEDs) select 0;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        uiSleep 0.5;
        PRESS("down");
        ["speed dial in the list", DETAIL, _code] EQ;
        PRESS("call");
        ["dialing", [{zrn_phone_state == "explosive"}, 3] WAIT] OK;
        SHOT("explosive");
        ["detonated", [{isNull _this}, 30, _explosive] WAIT] OK;
        ["call ended", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        closeDialog 0;
        player removeItem at_p1;
        player removeItem at_p2;
        uiSleep 0.5;
        ["no phone, no detonator", player call ace_explosives_fnc_getDetonators, []] EQ;
    }, 90],

    ["Number set by the mission", {
        zrn_phone_personalNumbers = createHashMap;
        player setVariable ["zrn_phone_number", "0800 12345", true];
        player addItem "ZRN_Phone";
        ["assigned", [{([player] call zrn_phone_fnc_getNumber) == "080012345"}, 8] WAIT] OK;
    }],

    ["Two neutral phones at once", {
        CLEAN;
        zrn_phone_personalNumbers = createHashMap;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["both ready", [{count zrn_phone_carried == 2}, 15] WAIT] OK;
        ["no neutral one left", "ZRN_Phone" in PHONES, false] EQ;
        ["two items", count PHONES, 2] EQ;
        at_p1 = ((zrn_phone_sims getOrDefault [zrn_phone_personalNumbers getOrDefault [getPlayerUID player, ""], createHashMap]) getOrDefault ["device", ""]);
        ["one is the personal phone", at_p1 in PHONES] OK;
        at_p2 = (PHONES - [at_p1]) param [0, ""];
        [format ["UID [%1], phones %2", getPlayerUID player, PHONES]] call autotest_fnc_log;
    }],

    ["Phone from another mission", {
        CLEAN;
        private _foreign = "ZRN_Phone_" + str (((parseNumber (at_p1 select [10])) + 500) % 999 + 1);
        player addItem _foreign;
        ["personal phone instead", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
        ["only one", PHONES, [at_p1]] EQ;
        ["never given out", _foreign in zrn_phone_foreignDevices] OK;
    }],

    ["Giving the phone away", {
        player removeItem at_p1;
        at_other addItem at_p1;
        uiSleep 0.5;
        player addItem "ZRN_Phone";
        ["got one", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        ["not the same", at_p1 in PHONES, false] EQ;
        at_other removeItem at_p1;
        private _new = PHONES select 0;
        player removeItem _new;
        private _holder = createVehicle ["GroundWeaponHolder", player modelToWorld [0, 5, 0], [], 0, "CAN_COLLIDE"];
        _holder addItemCargoGlobal [at_p1, 1];
        uiSleep 0.5;
        player addItem "ZRN_Phone";
        ["got one again", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        ["not while it is on the ground", at_p1 in PHONES, false] EQ;
        ["the one before instead", PHONES, [_new]] EQ;
        deleteVehicle _holder;
        CLEAN;
        player addItem "ZRN_Phone";
        ["personal one once it is gone", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
    }],

    ["AI unit with a number", {
        private _phones = (items at_other) select {"ZRN_Phone_" in _x};
        ["has a phone", count _phones, 1] EQ;
        ["number from Eden", [at_other] call zrn_phone_fnc_getNumber, "0800777"] EQ;
        private _phone = _phones param [0, ""];
        at_other removeItem _phone;
        player addItem _phone;
        ["player can take it", [{_this in zrn_phone_carried}, 10, _phone] WAIT] OK;
        ["number stays", (zrn_phone_carried getOrDefault [_phone, [""]]) select 0, "0800777"] EQ;
        player removeItem _phone;
        ["gone", [{!(_this in zrn_phone_carried)}, 5, _phone] WAIT] OK;
    }],

    ["Overfilled container", {
        CLEAN;
        private _loadout = getUnitLoadout player;
        for "_i" from 1 to 200 do {(uniformContainer player) addItemCargoGlobal ["FirstAidKit", 1]};
        (uniformContainer player) addItemCargoGlobal ["ZRN_Phone", 1];
        ["really overfilled", loadUniform player > 1] OK;
        ["swapped", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
        ["one phone", PHONES, [at_p1]] EQ;
        player setUnitLoadout _loadout;
        uiSleep 0.5;
    }],

    ["Device key opens and closes", {
        CLEAN;
        player addItem "ZRN_Phone";
        ["ready", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
        private _index = ace_common_deviceKeyHandlingArray findIf {(_x select 0) == localize "STR_ZRN_Phone_DisplayName"};
        at_toggle = (ace_common_deviceKeyHandlingArray select _index) select 3;
        isNil {call at_toggle};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        TYPE("5550123"); PRESS("call");
        isNil {call at_toggle};
        ["closed", [{isNull DISP}, 3] WAIT] OK;
        ["call was hung up", [{count zrn_phone_calls == 0}, 2] WAIT] OK;
    }],

    ["Missed call shows the caller", {
        player addItem "ZRN_Phone";
        ["second phone", [{count zrn_phone_carried == 2}, 10] WAIT] OK;
        at_p2 = (PHONES - [at_p1]) param [0, ""];
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        private _other = zrn_phone_deviceNumbers get at_p2;
        [zrn_phone_deviceNumbers get at_p1, _other, 2] call zrn_phone_fnc_addToLog;
        [at_p1, _other] call zrn_phone_fnc_handleMissedCall;
        ["caller", LINE, _other call zrn_phone_fnc_formatNumber] EQ;
        SHOT("missedcaller");
        PRESS("down");
        private _shown = ROW;
        [zrn_phone_deviceNumbers get at_p1, "4711", 2] call zrn_phone_fnc_addToLog;
        ["selection stays with a new entry", ROW, _shown] EQ;
        closeDialog 0;
        uiSleep 0.5;
    }],

    ["Sloppy code and unknown number", {
        at_event = []; at_call = [];
        private _id = ["zrn_phone_called", {at_event = _this}] call CBA_fnc_addEventHandler;
        ["5550199", {_caller = 1; _number = 2; _unit = 3; at_call = _this}, {_unit = 1; _device = 2; _callerNumber = 3; _number = 4; _result = 5; true}] call zrn_phone_fnc_registerNumber;
        ["registered again", ["5550199", {_number = 2; at_call = _this}, {_unit = 1; _device = 2; _callerNumber = 3; _number = 4; _result = 5; true}] call zrn_phone_fnc_registerNumber] OK;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        TYPE("5550199"); PRESS("call");
        ["connected", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["text", zrn_phone_result, localize "STR_ZRN_Phone_Connected"] EQ;
        uiSleep 0.2;
        ["event", at_event, [player, zrn_phone_deviceNumbers get at_p1, "5550199", "connected"]] EQ;
        ["code", at_call, [player, zrn_phone_deviceNumbers get at_p1, "5550199", [], ""]] EQ;
        ["zrn_phone_called", _id] call CBA_fnc_removeEventHandler;
        ["5550199"] call zrn_phone_fnc_unregisterNumber;
        closeDialog 0;
        uiSleep 0.5;
    }],

    ["Second explosive while the first is dialed", {
        private _explosive = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, 80, 0]);
        private _before = keys ace_explosives_cellphoneIEDs;
        [player, _explosive, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED;
        ["code", [{count ace_explosives_cellphoneIEDs > _this}, 5, count _before] WAIT] OK;
        private _code = ((keys ace_explosives_cellphoneIEDs) - _before) param [0, ""];
        ["number is saved on the phone", [{(((zrn_phone_carried get (_this select 0)) select 7) findIf {(_x select 1) == (_this select 1)}) != -1}, 5, [_device, _code]] WAIT] OK;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        zrn_phone_list = "quick";
        private _entries = (call zrn_phone_fnc_getListEntries) apply {_x select 1};
        ["used explosives are hidden", _entries findIf {_x in _before}, -1] EQ;
        ["new one is listed", _code in _entries] OK;
        player setVariable ["ace_explosives_dialing", true];
        TYPE(_code); PRESS("call");
        ["busy", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["text", zrn_phone_result, localize "STR_ZRN_Phone_Busy"] EQ;
        player setVariable ["ace_explosives_dialing", nil];
        ["phone can detonate", player call ace_explosives_fnc_canDetonate, (player call ace_explosives_fnc_hasPlacedExplosives)] EQ;
        deleteVehicle _explosive;
        closeDialog 0;
        uiSleep 0.5;
    }],

    ["Sounds and pictures", {
        private _oldAlert = +zrn_phone_alertSettings;
        private _fnc_keySound = {
            params ["_volume", "_key"];
            zrn_phone_alertSettings set [1, _volume];
            private _before = soundParams -1;
            [_key] call zrn_phone_fnc_playKeySound;
            uiSleep 0.02;
            private _new = ((soundParams -1) - _before) param [0, -1];
            private _params = [[], soundParams _new] select (_new != -1);
            uiSleep 0.3;
            if (_params isEqualTo []) exitWith {["", 0]};
            [((_params select 0) splitString "\/") select -1, round ((_params select 4) * 100)]
        };
        ["key sounds follow the volume", [[-1, "5"], [-1, "up"], [0, "5"], [0, "up"], [1, "5"], [5, "up"]] apply {(_x call _fnc_keySound) select 0}, ["", "", "", "key_vibrate.wss", "key_5.wss", "key_function.wss"]] EQ;
        private _volumes = [1, 3, 5] apply {([_x, "5"] call _fnc_keySound) select 1};
        ["louder with each step", _volumes select 0 < _volumes select 1 && {_volumes select 1 < _volumes select 2}, _volumes] OK;
        zrn_phone_alertSettings = _oldAlert;
        call zrn_phone_fnc_playDialTone;
        private _id = zrn_phone_sound;
        uiSleep 0.05;
        ["own dial tone", soundParams _id isNotEqualTo []] OK;
        stopSound _id;
        uiSleep 0.1;
        private _playing = soundParams -1;
        ["zrn_phone_dialTone", [player, 5, 10]] call CBA_fnc_localEvent;
        uiSleep 0.05;
        ["dial tone of somebody else", (soundParams -1) - _playing isNotEqualTo [], [_playing, soundParams -1]] OK;
        private _other = (createGroup west) createUnit ["B_Soldier_F", player modelToWorld [0.8, 0, 0], [], 0, "CAN_COLLIDE"];
        _other disableAI "all";
        _other setPosASL (AGLToASL (player modelToWorld [0.8, 0, 0]));
        uiSleep 0.2;
        _id = [_other] call zrn_phone_fnc_playVibration;
        ["vibration right next to it", _id != -1, [_id, _other distance player]] OK;
        stopSound _id;
        _other setPosASL (AGLToASL (player modelToWorld [4, 0, 0]));
        uiSleep 0.2;
        ["not further away", [_other] call zrn_phone_fnc_playVibration, -1] EQ;
        deleteVehicle _other;
        ["pictures", fileExists "\z\ace\addons\explosives\Data\UI\Cellphone_UI.paa"] OK;
        {
            private _id = playSoundUI [_x, 0.05];
            // The shortest one takes 0.07 s
            uiSleep 0.02;
            [_x, fileExists _x && {soundParams _id isNotEqualTo []}] OK;
            stopSound _id;
        } forEach ([
            "\z\ace\addons\explosives\Data\Audio\DialTone.wss",
            "\z\zrn\addons\phone\data\sounds\busy.wss",
            "\z\zrn\addons\phone\data\sounds\connected.wss",
            "\z\zrn\addons\phone\data\sounds\unavailable.wss",
            "\z\zrn\addons\phone\data\sounds\vibrate.wss",
            "z\zrn\addons\phone\data\sounds\message.wss",
            "\z\zrn\addons\phone\data\sounds\key_function.wss",
            "\z\zrn\addons\phone\data\sounds\key_vibrate.wss",
            "\z\zrn\addons\phone\data\sounds\key_star.wss",
            "\z\zrn\addons\phone\data\sounds\key_hash.wss"
        ] + (zrn_phone_ringtones apply {getText (configFile >> "ZRN_Phone_Ringtones" >> _x >> "sound")}));
    }],

    ["ACE Arsenal", {
        private _loadout = player call CBA_fnc_getLoadout;
        [_loadout] call ace_arsenal_fnc_replaceUniqueItemsLoadout;
        ["export has no numbered class", at_p1 in str _loadout, false] EQ;
        ["export has the phone", "ZRN_Phone" in str _loadout] OK;
        [player, player, true] call ace_arsenal_fnc_openBox;
        ["open", [{!isNull findDisplay 1127001}, 20] WAIT] OK;
        uiSleep 1;
        player removeItem at_p1; player removeItem at_p2;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        uiSleep 1;
        ["not swapped while open", {_x == "ZRN_Phone"} count PHONES, 2] EQ;
        (findDisplay 1127001) closeDisplay 2;
        ["both are back", [{at_p1 in zrn_phone_carried && {at_p2 in zrn_phone_carried}}, 15] WAIT] OK;
        ["no more than two", count PHONES, 2] EQ;
        uiSleep 1;
    }, 60],

    ["Vanilla arsenal", {
        ["Open", [true]] spawn BIS_fnc_arsenal;
        ["open", [{zrn_phone_arsenalOpen}, 90] WAIT] OK;
        uiSleep 1;
        ["neutral phones", PHONES, ["ZRN_Phone", "ZRN_Phone"]] EQ;
        (uiNamespace getVariable ["RscDisplayArsenal", displayNull]) closeDisplay 2;
        ["closed", [{!zrn_phone_arsenalOpen}, 15] WAIT] OK;
        ["both are back", [{at_p1 in zrn_phone_carried && {at_p2 in zrn_phone_carried}}, 15] WAIT] OK;
        ["no more than two", count PHONES, 2] EQ;
        uiSleep 1;
    }, 150],

    ["Changing the unit", {
        private _old = player;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        at_other addItem "ZRN_Phone";
        selectPlayer at_other;
        ["closed", [{isNull DISP}, 3] WAIT] OK;
        ["phone of the new unit", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        [format ["new unit: UID [%1], isPlayer %2, phones %3", getPlayerUID player, isPlayer player, PHONES]] call autotest_fnc_log;
        ["not the ones of the old unit", {_x in [at_p1, at_p2]} count (keys zrn_phone_carried) == 0] OK;
        selectPlayer _old;
        ["phones of the old unit", [{at_p1 in zrn_phone_carried && {at_p2 in zrn_phone_carried}}, 10] WAIT] OK;
    }],

    ["Closed when the player dies", {
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        ["handler", !isNil {player getVariable "cba_events_playerEvents_zrn_phone_killed"}] OK;
        closeDialog 0;
    }],

    ["Vanilla arsenal keeps looted phones", {
        CLEAN;
        private _number = [""] call zrn_phone_fnc_generateNumber;
        at_looted = [_number] call zrn_phone_fnc_createDevice;
        player addItem at_looted;
        ["ready", [{at_looted in zrn_phone_carried}, 10] WAIT] OK;
        ["Open", [true]] spawn BIS_fnc_arsenal;
        ["open", [{zrn_phone_arsenalOpen}, 90] WAIT] OK;
        uiSleep 1;
        ["neutral in the arsenal", PHONES, ["ZRN_Phone"]] EQ;
        (uiNamespace getVariable ["RscDisplayArsenal", displayNull]) closeDisplay 2;
        ["closed", [{!zrn_phone_arsenalOpen}, 15] WAIT] OK;
        uiSleep 2;
        ["still the same unit", player != at_other, player] OK;
        ["same phone as before", PHONES, [at_looted]] EQ;
        ["same number", (zrn_phone_carried getOrDefault [at_looted, [""]]) select 0, _number] EQ;
        CLEAN;
    }, 150],

    ["List doesn't shift while it is open", {
        CLEAN;
        player addItem "ZRN_Phone";
        ["ready", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
        private _before = keys ace_explosives_cellphoneIEDs;
        private _explosives = [90, 100, 110] apply {
            private _explosive = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, _x, 0]);
            [player, _explosive, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED;
            _explosive
        };
        ["codes", [{count ace_explosives_cellphoneIEDs >= _this}, 5, count _before + 3] WAIT] OK;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        PRESS("down"); PRESS("down");
        private _shown = DETAIL;
        private _count = count zrn_phone_entries;
        private _first = (zrn_phone_entries select 0) select 1;
        deleteVehicle ((ace_explosives_cellphoneIEDs get _first) select 0);
        uiSleep 1.5;
        ["same entry on the screen", DETAIL, _shown] EQ;
        ["same length", count zrn_phone_entries, _count] EQ;
        ["same entry for the call key", ((zrn_phone_entries select zrn_phone_index) select 1) call zrn_phone_fnc_formatNumber, _shown] EQ;
        PRESS("clear"); PRESS("down");
        ["gone after opening it again", (zrn_phone_entries findIf {(_x select 1) == _first}), -1] EQ;
        {deleteVehicle _x} forEach _explosives;
        closeDialog 0;
        uiSleep 0.5;
    }],

    ["Calling back by typing the number", {
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        private _own = zrn_phone_deviceNumbers get at_p1;
        [_own, "4712", 2] call zrn_phone_fnc_addToLog;
        [at_p1, "4712"] call zrn_phone_fnc_handleMissedCall;
        ["missed", zrn_phone_unread getOrDefault [at_p1, []], ["4712"]] EQ;
        [_own, "4713", 2] call zrn_phone_fnc_addToLog;
        [at_p1, "4713"] call zrn_phone_fnc_handleMissedCall;
        ["newest caller", LINE, "4713" call zrn_phone_fnc_formatNumber] EQ;
        TYPE("4713"); PRESS("call");
        ["first result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        PRESS("clear");
        ["the other caller is left", LINE, "4712" call zrn_phone_fnc_formatNumber] EQ;
        TYPE("4712"); PRESS("call");
        ["result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        PRESS("clear");
        ["own number again", LINE, _own call zrn_phone_fnc_formatNumber] EQ;
        ["nothing missed", zrn_phone_unread getOrDefault [at_p1, []], []] EQ;
        closeDialog 0;
        uiSleep 0.5;
    }],

    ["Rings during the call", {
        CLEAN;
        private _old = +zrn_phone_alertSettings;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["two phones", [{count zrn_phone_carried == 2}, 10] WAIT] OK;
        at_p2 = (PHONES - [at_p1]) param [0, ""];
        zrn_phone_unread = createHashMap;
        private _to = zrn_phone_deviceNumbers get at_p1;
        at_ids = [];
        {
            _x params ["_name", "_volume"];
            zrn_phone_alertSettings = ["ZRN_Beep", _volume];
            isNil {[at_p2] call zrn_phone_fnc_openPhone};
            TYPE(_to); PRESS("call");
            uiSleep 2;
            at_ids = zrn_phone_ringing getOrDefault [at_p1, []];
            private _params = at_ids apply {soundParams _x};
            [format ["%1: %2", _name, _params]] call autotest_fnc_log;
            [_name + ": one sound", count at_ids, [1, 0] select (_volume == -1)] EQ;
            [_name + ": still playing after 2 s", _params findIf {_x isEqualTo []}, -1] EQ;
            ["result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
            uiSleep 0.3;
            [_name + ": forgotten", at_p1 in zrn_phone_ringing, false] EQ;
            [_name + ": stopped", at_ids findIf {soundParams _x isNotEqualTo []}, -1] EQ;
            closeDialog 0;
            uiSleep 1;
        } forEach [["ring", 3], ["vibrate", 0], ["silent", -1]];
        ["three missed calls", count (zrn_phone_unread getOrDefault [at_p1, []]), 3] EQ;
        zrn_phone_alertSettings = _old;
    }, 60],

    ["Hanging up early is a missed call", {
        private _old = +zrn_phone_alertSettings;
        zrn_phone_alertSettings = ["ZRN_Elise", 3];
        zrn_phone_unread = createHashMap;
        isNil {[at_p2] call zrn_phone_fnc_openPhone};
        TYPE((zrn_phone_deviceNumbers get at_p1)); PRESS("call");
        ["ringing", [{at_p1 in zrn_phone_ringing}, 2] WAIT] OK;
        PRESS("end");
        ["stopped", [{!(at_p1 in zrn_phone_ringing)}, 1] WAIT] OK;
        at_tone = {(soundParams (-1)) findIf {"message.wss" in toLowerANSI ((soundParams _x) param [0, ""])} != -1};
        uiSleep 0.5;
        ["pause before the short tone", call at_tone, false] EQ;
        ["short tone", [{call at_tone}, 1.5] WAIT] OK;
        ["missed", zrn_phone_unread getOrDefault [at_p1, []], [zrn_phone_deviceNumbers get at_p2]] EQ;
        uiSleep 4;
        ["only once", count (zrn_phone_unread getOrDefault [at_p1, []]), 1] EQ;
        ["no calls left", count zrn_phone_calls, 0] EQ;

        // Calling the own number doesn't ring
        TYPE((zrn_phone_deviceNumbers get at_p2)); PRESS("call");
        uiSleep 1;
        ["own number", at_p2 in zrn_phone_ringing, false] EQ;
        ["busy", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        closeDialog 0;
        zrn_phone_alertSettings = _old;
        CLEAN;
    }, 40],

    ["Three rows, the selected one is inverted", {
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        isNil {[(keys zrn_phone_carried) select 0] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        ["nothing on the start screen", [ROWS, INVERTED], [["", "", ""], []]] EQ;
        PRESS("select");
        private _items = ["Contacts", "Messages", "CallList", "Ringtone", "Volume", "Apps"] apply {localize ("STR_ZRN_Phone_" + _x)};
        ["first", [ROWS, INVERTED], [_items select [0, 3], [30]]] EQ;
        PRESS("down");
        ["second", [ROWS, INVERTED], [_items select [0, 3], [31]]] EQ;
        PRESS("down"); PRESS("down");
        ["in the middle", [ROWS, INVERTED], [_items select [2, 3], [31]]] EQ;
        SHOT("rows");
        PRESS("down"); PRESS("down");
        ["last", [ROWS, INVERTED], [_items select [3, 3], [32]]] EQ;
        ["line is empty", LINE, ""] EQ;
        PRESS("clear");
        ["gone again", [ROWS, INVERTED, DETAIL], [["", "", ""], [], ""]] EQ;
        TYPE("4711"); PRESS("down");
        ["options", [ROWS, INVERTED, DETAIL], [zrn_phone_entries apply {_x select 0}, [30], "1/3"]] EQ;
        PRESS("end");
    }, 30],

    // Without a real mouse, only the order of the events is simulated
    ["Fast clicks", {
        private _ctrl = DISP displayCtrl 105;
        zrn_phone_input = "";
        zrn_phone_mouse = [false, -1];
        private _fnc_down = {isNil {[_ctrl, 0, false] call zrn_phone_fnc_onMouseDown}};
        private _fnc_double = {isNil {[_ctrl, 0, true] call zrn_phone_fnc_onMouseDown}};
        private _fnc_up = {isNil {[_ctrl, 0] call zrn_phone_fnc_onMouseUp}};
        private _fnc_wait = {private _frame = diag_frameNo; waitUntil {diag_frameNo > _frame + 1}};
        call _fnc_down; call _fnc_wait; call _fnc_up; call _fnc_wait; call _fnc_double; call _fnc_wait; call _fnc_up;
        ["only reported as a double click", zrn_phone_input, "55"] EQ;
        call _fnc_wait;
        call _fnc_down; call _fnc_wait; call _fnc_double; call _fnc_up;
        ["double click after a normal one", zrn_phone_input, "555"] EQ;
        call _fnc_wait;
        isNil {[_ctrl, 0, false] call zrn_phone_fnc_onMouseDown; [_ctrl, 0] call zrn_phone_fnc_onMouseUp; [_ctrl, 0, true] call zrn_phone_fnc_onMouseDown};
        ["double click after releasing", zrn_phone_input, "5555"] EQ;
        call _fnc_wait; call _fnc_up; call _fnc_wait;
        isNil {[_ctrl, 0, true] call zrn_phone_fnc_onMouseDown; [_ctrl, 0, false] call zrn_phone_fnc_onMouseDown};
        ["double click reported first", zrn_phone_input, "55555"] EQ;
        isNil {[_ctrl, 1, false] call zrn_phone_fnc_onMouseDown};
        ["right button", zrn_phone_input, "55555"] EQ;
        zrn_phone_input = "";
    }],

    ["Clock, date and volume on every screen", {
        private _old = +zrn_phone_alertSettings;
        private _fnc_status = {[TXT(16) select [0, 5], TXT(16) select [5]]};
        private _date = format ["  %1 Jun %2", date select 2, date select 0];
        private _fnc_isTime = {_this in [[dayTime, "HH:MM"] call BIS_fnc_timeToString, [dayTime - 1 / 60, "HH:MM"] call BIS_fnc_timeToString]};
        zrn_phone_unread = createHashMap;
        PRESS("end");
        ["start screen", [((call _fnc_status) select 0) call _fnc_isTime, (call _fnc_status) select 1, TXT(10)], [true, _date, localize "STR_ZRN_Phone_MyNumber"]] EQ;
        PRESS("call");
        ["call key opens the call list", [zrn_phone_state, zrn_phone_list], ["list", "calls"]] EQ;
        PRESS("clear");
        ["back at the start", zrn_phone_state, "idle"] EQ;
        PRESS("select");
        ["keys below the display", [TXT(13), TXT(14)], [localize "STR_ZRN_Phone_Select", localize "STR_ZRN_Phone_Back"]] EQ;
        ["menu", [((call _fnc_status) select 0) call _fnc_isTime, (call _fnc_status) select 1, TXT(10)], [true, _date, format ["%1 1/6", localize "STR_ZRN_Phone_Menu"]]] EQ;
        PRESS("down"); PRESS("select"); PRESS("select");
        ["writing", [zrn_phone_state, (call _fnc_status) select 1], ["text", _date]] EQ;
        PRESS("end"); TYPE("4711");
        ["typing", [(call _fnc_status) select 1, TXT(10), LINE], [_date, localize "STR_ZRN_Phone_Number", "4711"]] EQ;
        PRESS("call");
        ["calling", [(call _fnc_status) select 1, TXT(10), LINE], [_date, localize "STR_ZRN_Phone_Calling", "4711"]] EQ;
        ["result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["result with the number", [(call _fnc_status) select 1, TXT(10), LINE], [_date, "4711", localize "STR_ZRN_Phone_Unavailable"]] EQ;
        SHOT("result");
        PRESS("end"); PRESS("select"); PRESS("up"); PRESS("up");
        private _shown = [];
        {
            zrn_phone_alertSettings set [1, _x];
            call zrn_phone_fnc_updateDisplay;
            private _icon = (TXT(40) splitString "\/") select -1;
            _shown pushBack [_icon, {ctrlShown (DISP displayCtrl _x)} count [41, 42, 43, 44, 45], ctrlShown (DISP displayCtrl 45)];
            if (_x in [-1, 0, 3, 5]) then {SHOT("volume" + str (_x + 1))};
        } forEach [-1, 0, 1, 3, 5];
        ["volume", _shown, [["volume_silent_ca.paa", 0, false], ["volume_vibrate_ca.paa", 0, false], ["volume_ca.paa", 1, false], ["volume_ca.paa", 3, false], ["volume_ca.paa", 5, true]]] EQ;
        {
            ["file of " + _x, fileExists ("\z\zrn\addons\phone\ui\" + _x)] OK;
        } forEach ["background_ca.paa", "reception_ca.paa", "reception_none_ca.paa", "volume_silent_ca.paa", "volume_vibrate_ca.paa", "volume_ca.paa"];
        zrn_phone_alertSettings = _old;

        private _number = zrn_phone_deviceNumbers get zrn_phone_device;
        _shown = [];
        {
            [_number, _x] call zrn_phone_fnc_setReception;
            uiSleep 0.1;
            _shown pushBack [(TXT(50) splitString "\/") select -1, {ctrlShown (DISP displayCtrl _x)} count [51, 52, 53, 54, 55]];
            if (_x in [0, 2]) then {SHOT("reception" + str _x)};
        } forEach [0, 1, 2, 4, 7];
        ["reception", _shown, [["reception_none_ca.paa", 0], ["reception_ca.paa", 1], ["reception_ca.paa", 2], ["reception_ca.paa", 4], ["reception_ca.paa", 5]]] EQ;
        ["nothing to change", [_number] call zrn_phone_fnc_setReception, 0] EQ;
        closeDialog 0;
        CLEAN;
    }, 50],

    ["Volume by holding an arrow", {
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        private _old = +zrn_phone_alertSettings;
        zrn_phone_alertSettings = ["ZRN_Beep", 3];
        isNil {[(keys zrn_phone_carried) select 0] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        private _fnc_down = {isNil {[_this] call zrn_phone_fnc_pressKey; [_this] call zrn_phone_fnc_holdKey}};

        "up" call _fnc_down;
        ["nothing while it is down", [zrn_phone_state, zrn_phone_alertSettings select 1], ["idle", 3]] EQ;
        uiSleep 0.2;
        isNil {[] call zrn_phone_fnc_releaseKey};
        ["short press opens the list", [zrn_phone_state, zrn_phone_list, zrn_phone_alertSettings select 1], ["list", "quick", 3]] EQ;
        PRESS("end");
        uiSleep 1;
        ["no volume afterwards", zrn_phone_alertSettings select 1, 3] EQ;

        "up" call _fnc_down;
        ["louder", [{zrn_phone_alertSettings select 1 == 4}, 2] WAIT] OK;
        ["and louder", [{zrn_phone_alertSettings select 1 == 5}, 2] WAIT] OK;
        uiSleep 1;
        ["ends at the loudest", zrn_phone_alertSettings select 1, 5] EQ;
        isNil {[] call zrn_phone_fnc_releaseKey};
        ["long press doesn't open the list", zrn_phone_state, "idle"] EQ;

        "down" call _fnc_down;
        ["down to silent", [{zrn_phone_alertSettings select 1 == -1}, 6] WAIT] OK;
        SHOT("held");
        uiSleep 1;
        isNil {[] call zrn_phone_fnc_releaseKey};
        ["still silent on the start screen", [zrn_phone_state, zrn_phone_alertSettings select 1], ["idle", -1]] EQ;
        ["saved", profileNamespace getVariable "zrn_phone_alertSettings", ["ZRN_Beep", -1]] EQ;

        zrn_phone_keysDown = [];
        private _holdID = -1;
        isNil {[DISP, 0xD0] call zrn_phone_fnc_onKeyDown; _holdID = zrn_phone_holdID; [DISP, 0xD0] call zrn_phone_fnc_onKeyDown};
        ["repeated key", [zrn_phone_state, zrn_phone_heldArrow, zrn_phone_holdID == _holdID], ["idle", "down", true]] EQ;
        isNil {[] call zrn_phone_fnc_releaseKey; [0x0E] call zrn_phone_fnc_releaseKey};
        ["other keys don't release it", [zrn_phone_state, zrn_phone_heldArrow, zrn_phone_holdID == _holdID], ["idle", "down", true]] EQ;
        isNil {zrn_phone_keysDown = []; [0xD0] call zrn_phone_fnc_releaseKey};
        ["list", zrn_phone_state, "list"] EQ;

        zrn_phone_alertSettings = _old;
        profileNamespace setVariable ["zrn_phone_alertSettings", _old];
        closeDialog 0;
        CLEAN;
    }, 40],

    ["Two checks in the same frame", {
        CLEAN;
        private _foreign = "ZRN_Phone_" + str (((parseNumber (at_p1 select [10])) + 700) % 999 + 1);
        private _log = [];
        isNil {
            player addItem _foreign;
            _log pushBack PHONES;
            player call zrn_phone_fnc_handleLoadout;
            _log pushBack PHONES;
            player call zrn_phone_fnc_handleLoadout;
            _log pushBack PHONES;
        };
        uiSleep 1;
        _log pushBack PHONES;
        [format ["added, first check, second check, later: %1", _log]] call autotest_fnc_log;
        ["only one phone", [count PHONES, _foreign in PHONES], [1, false]] EQ;
        ["it is known", keys zrn_phone_carried, PHONES] EQ;
        player addItem "ZRN_Phone";
        ["further phones still work", [{count zrn_phone_carried == 2}, 5] WAIT] OK;
        CLEAN;
    }],

    ["Symbols of calls", {
        CLEAN;
        player addItem "ZRN_Phone";
        ["ready", [{at_p1 in zrn_phone_carried}, 10] WAIT] OK;
        private _own = zrn_phone_deviceNumbers get at_p1;
        (zrn_phone_sims get _own) set ["log", []];
        zrn_phone_unread deleteAt at_p1;
        ["5550150", {}] call zrn_phone_fnc_registerNumber;
        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        private _fnc_type = {(((zrn_phone_sims get _own) get "log") param [0, ["", -1]]) select [0, 2]};
        private _fnc_icon = {
            private _control = DISP displayCtrl _this;
            if (!ctrlShown _control) exitWith {""};
            ((ctrlText _control) splitString "\/") select -1
        };
        ["no symbol without news", 38 call _fnc_icon, ""] EQ;
        TYPE("5550150"); PRESS("call");
        uiSleep 0.5;
        ["not connected yet", call _fnc_type, ["5550150", 0]] EQ;
        ["connected", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["logged as connected", call _fnc_type, ["5550150", 1]] EQ;
        ["still one entry", count ((zrn_phone_sims get _own) get "log"), 1] EQ;
        PRESS("clear");
        TYPE("5550151"); PRESS("call");
        ["unavailable", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["logged as unavailable", call _fnc_type, ["5550151", 3]] EQ;
        PRESS("clear");
        ["5550153", {}, {false}] call zrn_phone_fnc_registerNumber;
        TYPE("5550153"); PRESS("call");
        ["busy", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["logged as failed", call _fnc_type, ["5550153", 0]] EQ;
        PRESS("clear");
        [_own, "5550152", 2] call zrn_phone_fnc_addToLog;
        [at_p1, "5550152"] call zrn_phone_fnc_handleMissedCall;
        ["symbol on the start screen", [LINE, 38 call _fnc_icon], ["5550152" call zrn_phone_fnc_formatNumber, "call_missed_ca.paa"]] EQ;
        SHOT("missedicon");
        PRESS("select"); PRESS("down"); PRESS("down"); PRESS("select");
        ["call list", zrn_phone_list, "calls"] EQ;
        ["symbols", [35, 36, 37] apply {_x call _fnc_icon}, ["call_missed_ca.paa", "call_failed_ca.paa", "call_unavailable_ca.paa"]] EQ;
        ["numbers", ROWS apply {trim _x}, ["5550152", "5550153", "5550151"] apply {_x call zrn_phone_fnc_formatNumber}] EQ;
        ["files", [35, 36, 37] findIf {!fileExists ctrlText (DISP displayCtrl _x)}, -1] EQ;
        SHOT("calls");
        for "_i" from 1 to 3 do {PRESS("down")};
        ["connected one is the last", [ROW, 37 call _fnc_icon], ["5550150" call zrn_phone_fnc_formatNumber, "call_connected_ca.paa"]] EQ;
        SHOT("callsend");
        PRESS("clear");
        ["none in the menu", [35, 36, 37, 38] apply {_x call _fnc_icon}, ["", "", "", ""]] EQ;
        private _used = (keys ace_explosives_cellphoneIEDs) select {isNull ((ace_explosives_cellphoneIEDs get _x) select 0)};
        ["there is a used explosive", _used isNotEqualTo []] OK;
        [player, at_p1, _used param [0, ""]] call zrn_phone_fnc_dial;
        ["used explosive is a failed call", call _fnc_type, [_used param [0, ""], 0]] EQ;
        ["5550150"] call zrn_phone_fnc_unregisterNumber;
        ["5550153"] call zrn_phone_fnc_unregisterNumber;
        closeDialog 0;
        CLEAN;
    }, 60],

    ["Switched off", {
        CLEAN;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 2}, 15] WAIT] OK;
        private _p2 = (PHONES - [at_p1]) param [0, ""];
        private _n1 = zrn_phone_deviceNumbers get at_p1;
        private _n2 = zrn_phone_deviceNumbers get _p2;
        private _sim = zrn_phone_sims get _n1;
        zrn_phone_unread = createHashMap;
        at_power = [];
        private _eh = ["zrn_phone_powered", {at_power pushBack _this}] call CBA_fnc_addEventHandler;
        private _fnc_isOn = {(zrn_phone_carried get at_p1) select 5};

        isNil {[at_p1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        isNil {["end"] call zrn_phone_fnc_pressKey; ["end"] call zrn_phone_fnc_holdKey};
        uiSleep 0.5;
        isNil {[] call zrn_phone_fnc_releaseKey};
        uiSleep 1.2;
        ["short press doesn't switch off", call _fnc_isOn, true] EQ;
        isNil {["end"] call zrn_phone_fnc_pressKey; ["end"] call zrn_phone_fnc_holdKey};
        ["long press switches off", [{!((zrn_phone_carried get at_p1) select 5)}, 3] WAIT] OK;
        uiSleep 1.3;
        isNil {[] call zrn_phone_fnc_releaseKey};
        ["off", [call _fnc_isOn, _sim get "isOn", zrn_phone_state], [false, false, "off"]] EQ;
        ["empty display", [10, 12, 13, 14, 15, 16, 20, 30, 31, 32] findIf {TXT(_x) != ""}, -1] EQ;
        ["no bars and lines", [17, 18, 38, 35, 40, 41, 45, 50, 51, 55] findIf {ctrlShown (DISP displayCtrl _x)}, -1] EQ;
        SHOT("off");
        TYPE("55"); PRESS("select"); PRESS("up"); PRESS("call");
        ["keys do nothing", [zrn_phone_state, zrn_phone_input], ["off", ""]] EQ;
        ["API event", at_power, [[_n1, false]]] EQ;

        // Calls don't get through and leave nothing behind
        private _count = count (_sim get "log");
        isNil {[_p2] call zrn_phone_fnc_openPhone};
        TYPE(_n1); PRESS("call");
        uiSleep 1;
        ["doesn't ring", at_p1 in zrn_phone_ringing, false] EQ;
        ["result", [{zrn_phone_state == "result"}, 9] WAIT] OK;
        ["not reachable", zrn_phone_result, localize "STR_ZRN_Phone_Unreachable"] EQ;
        SHOT("unreachable");
        uiSleep 0.5;
        ["no missed call", [count (_sim get "log"), at_p1 in zrn_phone_unread], [_count, false]] EQ;
        ["logged as failed", (((zrn_phone_sims get _n2) get "log") select 0) select [0, 2], [_n1, 0]] EQ;
        closeDialog 0;

        // Messages wait
        private _messages = count (_sim get "messages");
        ["accepted", [_n1, "later", "HQ"] call zrn_phone_fnc_sendMessage, 1] EQ;
        ["not delivered", [count (_sim get "messages"), count ((zrn_phone_pending getOrDefault [_n1, [0, []]]) select 1)], [_messages, 1]] EQ;
        ["zrn_phone_dial", [player, at_p1, _n2]] call CBA_fnc_serverEvent;
        ["can't call", count zrn_phone_calls, 0] EQ;
        ["switched on", [_n1] call zrn_phone_fnc_setPower, 1] EQ;
        ["already on", [_n1] call zrn_phone_fnc_setPower, 0] EQ;
        ["message arrives", [{count (_this get "messages") > 0 && {(((_this get "messages") select 0) select 2) == "later"}}, 6, _sim] WAIT] OK;
        ["nothing left", _n1 in zrn_phone_pending, false] EQ;

        // Switched off while it rings
        zrn_phone_unread = createHashMap;
        ["zrn_phone_dial", [player, _p2, _n1]] call CBA_fnc_serverEvent;
        ["rings", [{at_p1 in zrn_phone_incoming}, 2] WAIT] OK;
        uiSleep 0.5;
        ["zrn_phone_requestPower", [at_p1, false]] call CBA_fnc_serverEvent;
        uiSleep 0.3;
        ["silent", [at_p1 in zrn_phone_ringing, at_p1 in zrn_phone_incoming], [false, false]] EQ;
        ["still a missed call", [{at_p1 in zrn_phone_unread}, 8] WAIT] OK;
        [_n1] call zrn_phone_fnc_setPower;
        ["zrn_phone_powered", _eh] call CBA_fnc_removeEventHandler;

        ["entries in the inventory", ["zrn_phone_open", "zrn_phone_power_true", "zrn_phone_power_false"] - keys (cba_ui_ItemContextMenuOptions getOrDefault ["ZRN_Phone", createHashMap]), []] EQ;
        ["action for each phone with its power switch", (player call zrn_phone_fnc_addPhoneActions) apply {count (_x select 1)}, [1, 1]] EQ;
        zrn_phone_unread = createHashMap;
        CLEAN;
    }, 90],

    ["Explosive rings several times", {
        CLEAN;
        private _iedConfig = configFile >> "CfgAmmo" >> "IEDLandSmall_Remote_Ammo";
        private _files = ("true" configClasses (configFile >> "ZRN_Phone_Ringtones")) apply {getText (_x >> "sound")};
        private _seen = [];
        for "_i" from 1 to 200 do {_seen pushBackUnique ((_iedConfig call zrn_phone_fnc_getExplosiveRingtone) select 0)};
        ["all ringtones of the phone", _files - _seen, []] EQ;
        ["nothing else", _seen - _files, []] EQ;
        {
            private _id = playSoundUI [getText (_x >> "sound"), 0.01];
            uiSleep 0.05;
            private _length = (soundParams _id) param [2, -1];
            stopSound _id;
            [format ["duration of %1", configName _x], abs (_length - getNumber (_x >> "duration")) < 0.1, [_length, getNumber (_x >> "duration")]] OK;
        } forEach ("true" configClasses (configFile >> "ZRN_Phone_Ringtones"));

        zrn_phone_explosiveRingsMin = 3; zrn_phone_explosiveRingsMax = 3;
        private _explosive = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, 70, 0]);
        private _before = keys ace_explosives_cellphoneIEDs;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        private _device = (keys zrn_phone_carried) select 0;
        ["phone is a detonator", "ACE_Cellphone" in (player call ace_explosives_fnc_getDetonators)] OK;
        ["phone can be used for placing", "ACE_Cellphone" in (items player), false] EQ;
        [player, _explosive, "IEDLandSmall_Remote_Mag", [configFile >> "ACE_Triggers" >> "Cellphone"]] call ace_explosives_fnc_addCellphoneIED;
        ["code", [{count ace_explosives_cellphoneIEDs > _this}, 5, count _before] WAIT] OK;
        private _code = ((keys ace_explosives_cellphoneIEDs) - _before) param [0, ""];
        ["number is saved on the phone", [{(((zrn_phone_carried get (_this select 0)) select 7) findIf {(_x select 1) == (_this select 1)}) != -1}, 5, [_device, _code]] WAIT] OK;
        at_rings = [];
        at_handler = {at_rings pushBack diag_tickTime; true};
        [at_handler] call ace_explosives_fnc_addDetonateHandler;
        [player, _code] call zrn_phone_fnc_dialExplosive;
        ["dialing", player getVariable ["ace_explosives_dialing", false], true] EQ;
        ["detonated", [{isNull _this}, 40, _explosive] WAIT] OK;
        [format ["rings and detonation, seconds from the first one: %1", at_rings apply {round ((_x - (at_rings select 0)) * 10) / 10}]] call autotest_fnc_log;
        // The handler is also asked for the detonation itself
        ["three rings", count at_rings >= 4] OK;
        ["one after another", (at_rings param [1, 0]) - (at_rings param [0, 0]) > 1 && {(at_rings param [2, 0]) - (at_rings param [1, 0]) > 1}, at_rings] OK;
        ace_explosives_detonationHandlers = ace_explosives_detonationHandlers - [at_handler];
        ["call is over", [{!(player getVariable ["ace_explosives_dialing", false])}, 3] WAIT] OK;
        zrn_phone_explosiveRingsMin = 1; zrn_phone_explosiveRingsMax = 1;
        player removeItem _device;
        ["not a detonator without the phone", [{!("ACE_Cellphone" in (player call ace_explosives_fnc_getDetonators))}, 3] WAIT] OK;
    }, 90],

    ["Phones transmit", {
        CLEAN;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 2}, 15] WAIT] OK;
        private _p2 = (PHONES - [at_p1]) param [0, ""];
        private _n1 = zrn_phone_deviceNumbers get at_p1;
        private _n2 = zrn_phone_deviceNumbers get _p2;
        ["nothing left over", [{count zrn_phone_transmissions == 0}, 10] WAIT] OK;
        at_numbers = [_n1, _n2]; // AI units have phones as well
        at_transmissions = [];
        private _eh = ["zrn_phone_transmitting", {if ((_this select 1) in at_numbers) then {at_transmissions pushBack [_this select 1, _this select 3, diag_tickTime]}}] call CBA_fnc_addEventHandler;
        private _fnc_events = {private _events = at_transmissions apply {_x select [0, 2]}; at_transmissions = []; _events sort true; _events};
        private _fnc_sorted = {_this sort true; _this};

        ["zrn_phone_dial", [player, at_p1, _n2]] call CBA_fnc_serverEvent;
        uiSleep 0.5;
        ["both during a call", call _fnc_events, [[_n1, true], [_n2, true]] call _fnc_sorted] EQ;
        uiSleep 3.5;
        ["until it ends", at_transmissions, []] EQ;
        ["zrn_phone_hangUp", [player]] call CBA_fnc_serverEvent;
        uiSleep 0.5;
        ["ends with the call", call _fnc_events, [[_n1, false], [_n2, false]] call _fnc_sorted] EQ;

        [_n2, false] call zrn_phone_fnc_setPower;
        ["zrn_phone_dial", [player, at_p1, _n2]] call CBA_fnc_serverEvent;
        uiSleep 0.5;
        ["leaving the network, and only the caller", call _fnc_events, [[_n2, true], [_n1, true]] call _fnc_sorted] EQ;
        ["all end", [{count zrn_phone_transmissions == 0}, 6] WAIT] OK;
        call _fnc_events;
        [_n2] call zrn_phone_fnc_setPower;
        uiSleep 3.5;
        call _fnc_events;

        ["zrn_phone_submitMessage", [player, at_p1, _n2, "ping"]] call CBA_fnc_serverEvent;
        ["sender and recipient", [{count at_transmissions == 4}, 8] WAIT, at_transmissions] OK;
        ["sender first", (at_transmissions param [0, [""]]) select 0, _n1] EQ;
        private _start = (at_transmissions param [0, ["", true, 0]]) select 2;
        private _end = (at_transmissions select {(_x select 0) == _n1 && {!(_x select 1)}}) param [0, ["", false, 0]] select 2;
        ["about three seconds", abs (_end - _start - 3) < 0.6, _end - _start] OK;
        call _fnc_events;

        // Two calls at once, the first one ends earlier
        ["zrn_phone_dial", [player, at_p1, _n2]] call CBA_fnc_serverEvent;
        zrn_phone_calls set ["other", [-5, _n2, _n1]];
        uiSleep 0.5;
        call _fnc_events;
        ["zrn_phone_hangUp", [player]] call CBA_fnc_serverEvent;
        uiSleep 0.5;
        ["still in the other call", at_transmissions, []] EQ;
        [_n2, false] call zrn_phone_fnc_setPower;
        uiSleep 0.5;
        ["switched off, still leaving the network", [_n2 in zrn_phone_transmissions, _n1 in zrn_phone_transmissions], [true, false]] EQ;
        uiSleep 3;
        ["then silent", _n2 in zrn_phone_transmissions, false] EQ;
        zrn_phone_calls deleteAt "other";
        [_n2] call zrn_phone_fnc_setPower;
        ["ended", [{count zrn_phone_transmissions == 0}, 6] WAIT] OK;
        call _fnc_events;

        // Every 1.5 to 4.5 s
        zrn_phone_pingInterval = 0.05;
        ["pings", [{count (at_transmissions select {_x select 1}) >= 3}, 20] WAIT] OK;
        zrn_phone_pingInterval = 0;
        ["all end again", [{count zrn_phone_transmissions == 0}, 6] WAIT] OK;
        call _fnc_events;
        [[_n1, _n2], false] call zrn_phone_fnc_setPower;
        uiSleep 3.5;
        call _fnc_events;
        zrn_phone_pingInterval = 0.05;
        uiSleep 6;
        zrn_phone_pingInterval = 0;
        ["none while they are off", at_transmissions, []] EQ;
        [[_n1, _n2]] call zrn_phone_fnc_setPower;
        ["zrn_phone_transmitting", _eh] call CBA_fnc_removeEventHandler;
        zrn_phone_unread = createHashMap;
        CLEAN;
    }, 120],

    ["Several phones, the last one is opened again", {
        zrn_phone_lastDevice = "";
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 3}, 20] WAIT] OK;
        private _own = ((zrn_phone_sims getOrDefault [zrn_phone_personalNumbers getOrDefault [getPlayerUID player, ""], createHashMap]) getOrDefault ["device", ""]);
        private _fnc_first = {(player call zrn_phone_fnc_getPhones) param [0, ""]};
        ["all of them once", [count (player call zrn_phone_fnc_getPhones), (player call zrn_phone_fnc_getPhones) - PHONES], [3, []]] EQ;
        ["own one first", call _fnc_first, _own] EQ;
        private _others = PHONES - [_own];
        private _last = _others select 1;
        isNil {[_last] call zrn_phone_fnc_openPhone};
        closeDialog 0;
        uiSleep 0.3;
        ["the last one", call _fnc_first, _last] EQ;

        // Same code as the device key
        private _index = ace_common_deviceKeyHandlingArray findIf {(_x select 0) == localize "STR_ZRN_Phone_DisplayName"};
        call ((ace_common_deviceKeyHandlingArray select _index) select 3);
        ["opened by the key", [!isNull DISP, zrn_phone_device], [true, _last]] EQ;
        closeDialog 0;
        uiSleep 0.3;

        player removeItem _last;
        ["gone", [{count zrn_phone_carried == 2}, 5] WAIT] OK;
        ["own one again", call _fnc_first, _own] EQ;
        player removeItem _own;
        ["only one left", [{count zrn_phone_carried == 1}, 5] WAIT] OK;
        ["the other one", call _fnc_first, _others select 0] EQ;
        zrn_phone_lastDevice = "";
        CLEAN;
    }, 50]
]
