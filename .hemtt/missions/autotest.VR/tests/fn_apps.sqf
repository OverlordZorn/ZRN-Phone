// Applications, alarm, timer and the folder for explosives
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define PRESS(KEY) [KEY] call zrn_phone_fnc_pressKey; [KEY] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey
#define TYPE(NUM) {PRESS(_x)} forEach (NUM splitString "")
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define SHOT(NAME) diag_log text format ["[SHOT] %1", NAME]; uiSleep 2.5
#define OPEN isNil {[at_device] call zrn_phone_fnc_openPhone}
#define LOC(KEY) (localize ("STR_ZRN_Phone_" + KEY))
#define SCREEN [TXT(10), trim TXT(12), TXT(15), TXT(13), TXT(14)]
#define EXTRA(INDEX) PRESS("end"); PRESS("select"); PRESS("up"); PRESS("select"); for "_i" from 0 to INDEX do {PRESS("down")}; PRESS("select")
#define KEYNAME (format ["%1_%2", at_device, clientOwner])

[
    ["Applications of the mission", {
        player allowDamage false;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
        at_alerts = +zrn_phone_alertSettings;
        at_speedDial = player getVariable ["ace_explosives_speedDial", []];
        player setVariable ["ace_explosives_speedDial", []];
        zrn_phone_unread = createHashMap;
        if (isNil "at_realAlarm") then {
            at_realAlarm = +(profileNamespace getVariable ["zrn_phone_realAlarm", []]);
            [[]] call zrn_phone_fnc_setRealAlarm;
        };
        zrn_phone_dueAlarms = createHashMap; zrn_phone_alarms = createHashMap; zrn_phone_timers = createHashMap;
        at_showApp = false;
        at_appLog = [];
        // Messages of other suites would be shown on the start screen
        zrn_phone_pending = createHashMap;
        {_y set ["messages", []]; _y set ["explosives", []]} forEach zrn_phone_sims;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        at_device = PHONES param [0, ""];
        OPEN;
        PRESS("select"); PRESS("up"); PRESS("select");
        ["hidden by the condition", zrn_phone_entries apply {_x select 0}, [LOC("Snake"), LOC("Alarm"), LOC("Timer"), LOC("RealTime")]] EQ;
        at_showApp = true;
        PRESS("clear"); PRESS("select");
        ["shown", zrn_phone_entries apply {_x select 0}, [LOC("Snake"), LOC("Alarm"), LOC("Timer"), LOC("RealTime"), "Codes", "Empty"]] EQ;
        PRESS("up"); PRESS("up");
        ["selected", [TXT(10), TXT(15)], [format ["%1 5/6", LOC("Apps")], "detail"]] EQ;
        SHOT("apps_extras");
        PRESS("select");
        ["opened", [zrn_phone_state, zrn_phone_app, at_appLog], ["app", "at_app", ["open"]]] EQ;
        ["content", [TXT(10), [20, 21, 22, 23] apply {TXT(_x)}, TXT(15), TXT(13), TXT(14)], ["Title", ["one", "two", "three", "four"], "info", "Left", LOC("Back")]] EQ;
        SHOT("apps_mission");
        PRESS("5"); PRESS("call"); PRESS("clear");
        ["handles keys", [zrn_phone_state, at_appLog], ["app", ["open", "5", "select", "clear"]]] EQ;
        PRESS("up"); PRESS("down"); PRESS("clear");
        ["goes back otherwise", [zrn_phone_state, zrn_phone_list, at_appLog select [4]], ["list", "apps", ["up", "down", "clear", "close"]]] EQ;
        at_appLog = [];
        PRESS("select"); PRESS("end");
        ["end key", [zrn_phone_state, at_appLog], ["idle", ["open", "close"]]] EQ;
        PRESS("select"); PRESS("up"); PRESS("select"); PRESS("up"); PRESS("up"); PRESS("select");
        closeDialog 0;
        uiSleep 0.2;
        ["closing", at_appLog, ["open", "close", "open", "close"]] EQ;
        OPEN;
        PRESS("select"); PRESS("up"); PRESS("select"); PRESS("up"); PRESS("select");
        ["without any code", [zrn_phone_app] + SCREEN, ["at_empty", "", "", "", "", LOC("Back")]] EQ;
        PRESS("5"); PRESS("clear");
        ["back", [zrn_phone_state, zrn_phone_list], ["list", "apps"]] EQ;
        at_showApp = false;
    }, 60],

    ["Set the alarm", {
        EXTRA(0);
        ["empty", SCREEN, [LOC("Alarm"), "__:__", LOC("Alarm_Format"), "", LOC("Back")]] EQ;
        TYPE("3");
        ["hours up to 23", zrn_phone_input, ""] EQ;
        TYPE("24"); 
        ["still up to 23", zrn_phone_input, "2"] EQ;
        TYPE("36");
        ["minutes up to 59", zrn_phone_input, "23"] EQ;
        TYPE("5");
        ["typing", SCREEN, [LOC("Alarm"), "23:5_", LOC("Alarm_Format"), "", LOC("Delete")]] EQ;
        PRESS("select");
        ["not complete yet", [zrn_phone_input, count zrn_phone_alarms], ["235", 0]] EQ;
        TYPE("91");
        ["complete", SCREEN, [LOC("Alarm"), "23:59", LOC("Alarm_Format"), LOC("Save"), LOC("Delete")]] EQ;
        SHOT("alarm_typing");
        PRESS("clear"); PRESS("clear"); PRESS("clear"); PRESS("clear");
        ["deleted", [zrn_phone_state, zrn_phone_input], ["app", ""]] EQ;
        TYPE("0630"); PRESS("select");
        ["set", SCREEN, [LOC("Alarm"), "06:30", "", LOC("Delete"), LOC("Back")]] EQ;
        // It is 12:06
        ["tomorrow", zrn_phone_alarms get at_device, [((date call zrn_phone_fnc_getDate) select 0) + 1, 390]] EQ;
        TYPE("1300"); PRESS("select");
        ["today", zrn_phone_alarms get at_device, [(date call zrn_phone_fnc_getDate) select 0, 780]] EQ;
        PRESS("clear");
        ["in the folder", TXT(15), "13:00"] EQ;
        PRESS("end");
        ["on the start screen", TXT(15), format ["%1 13:00", LOC("Alarm")]] EQ;
        SHOT("alarm_idle");
        EXTRA(0); PRESS("select");
        ["switched off", [count zrn_phone_alarms, trim TXT(12)], [0, "__:__"]] EQ;
        PRESS("end");
        ["nothing on the start screen", TXT(15), ""] EQ;
    }, 60],

    ["Day and time", {
        private _date = date;
        private _fnc_days = {
            private _days = _this apply {setDate _x; (date call zrn_phone_fnc_getDate) select 0};
            (_days select 1) - (_days select 0)
        };
        isNil {
            // The last day of a leap year is different in the game
            setDate [2036, 12, 31, 12, 0];
            at_leap = date;
            at_days = [
                [[2035, 12, 31, 12, 0], [2036, 1, 1, 12, 0]],
                [[2036, 2, 28, 12, 0], [2036, 2, 29, 12, 0]],
                [[2036, 2, 29, 12, 0], [2036, 3, 1, 12, 0]],
                [[2035, 2, 28, 12, 0], [2035, 3, 1, 12, 0]],
                [[2035, 6, 24, 12, 0], [2036, 6, 24, 12, 0]]
            ] apply {_x call _fnc_days};
            setDate _date;
        };
        [format ["2036-12-31 is %1", at_leap]] call autotest_fnc_log;
        ["days in between", at_days, [1, 1, 1, 1, 366]] EQ;
    }, 20],

    ["Alarm rings", {
        private _date = date;
        zrn_phone_alertSettings = [zrn_phone_ringtones select 1, 1];
        EXTRA(0); TYPE("1300"); PRESS("select"); PRESS("end");
        setDate [_date select 0, _date select 1, _date select 2, 12, 59];
        uiSleep 1.2;
        ["not yet", at_device in zrn_phone_dueAlarms, false] EQ;
        setDate [_date select 0, _date select 1, _date select 2, 11, 0];
        uiSleep 1.2;
        ["not when the time goes back", at_device in zrn_phone_dueAlarms, false] EQ;
        setDate [_date select 0, _date select 1, _date select 2, 15, 0];
        ["rings, also if the time was skipped", [{at_device in zrn_phone_dueAlarms}, 3] WAIT] OK;
        ["can be heard", [{count (zrn_phone_ringing getOrDefault [KEYNAME, []]) == 1}, 2] WAIT] OK;
        ["display", SCREEN, [LOC("Alarm"), "13:00", "", LOC("Stop"), ""]] EQ;
        SHOT("alarm_rings");
        private _id = zrn_phone_alarmID;
        ["rings again", [{zrn_phone_alarmID > _this && {count (zrn_phone_ringing getOrDefault [KEYNAME, []]) == 1}}, 6, _id] WAIT] OK;
        PRESS("select");
        ["stopped", [at_device in zrn_phone_dueAlarms, KEYNAME in zrn_phone_ringing, zrn_phone_state, TXT(10)], [false, false, "idle", LOC("MyNumber")]] EQ;
        uiSleep 7;
        ["stays silent", KEYNAME in zrn_phone_ringing, false] EQ;
        ["only once", count zrn_phone_alarms, 0] EQ;

        // Tomorrow
        EXTRA(0); TYPE("0630"); PRESS("select"); PRESS("end");
        setDate [_date select 0, _date select 1, _date select 2, 23, 59];
        uiSleep 1.2;
        ["not today", at_device in zrn_phone_dueAlarms, false] EQ;
        setDate [_date select 0, _date select 1, (_date select 2) + 1, 6, 30];
        ["tomorrow", [{at_device in zrn_phone_dueAlarms}, 3] WAIT] OK;
        // Calls for the phone still work afterwards
        PRESS("select");
        ["zrn_phone_incomingCall", [at_device, 1e5, "12345678"]] call CBA_fnc_localEvent;
        ["calls still ring", [{at_device in zrn_phone_ringing}, 2] WAIT] OK;
        [zrn_phone_dueAlarms, at_device] call {(_this select 0) set [_this select 1, ["x", "y", -5]]};
        call zrn_phone_fnc_updateDisplay;
        ["call first", TXT(10), LOC("IncomingCall")] EQ;
        PRESS("select");
        ["then the alarm", [at_device in zrn_phone_incoming, TXT(10)], [false, "x"]] EQ;
        PRESS("select");
        ["both gone", TXT(10), LOC("MyNumber")] EQ;

        // A call interrupts the sound of the alarm
        [at_device, "Alarm", "06:30"] call zrn_phone_fnc_startAlarm;
        ["alarm rings", [{KEYNAME in zrn_phone_ringing}, 2] WAIT] OK;
        ["zrn_phone_incomingCall", [at_device, 1e5 + 1, "12345678"]] call CBA_fnc_localEvent;
        ["only the call rings", [KEYNAME in zrn_phone_ringing, at_device in zrn_phone_ringing], [false, true]] EQ;
        PRESS("select");
        ["alarm is still shown", TXT(10), "Alarm"] EQ;
        ["and rings again", [{KEYNAME in zrn_phone_ringing}, 7] WAIT] OK;
        EXTRA(1);
        [at_device, "Alarm", "06:30"] call zrn_phone_fnc_startAlarm;
        ["shown in an application", [zrn_phone_app, TXT(10)], ["ZRN_Timer", "Alarm"]] EQ;
        PRESS("select");
        ["silenced in an application", [KEYNAME in zrn_phone_ringing, zrn_phone_app], [false, "ZRN_Timer"]] EQ;
        [at_device, "Alarm", "06:30"] call zrn_phone_fnc_startAlarm;
        PRESS("end");
        ["end key stops it as well", [zrn_phone_state, at_device in zrn_phone_dueAlarms], ["idle", false]] EQ;
        zrn_phone_ringingStopped deleteAt at_device;
        setDate _date;
    }, 90],

    ["Timer", {
        EXTRA(1);
        TYPE("7");
        ["any minutes", zrn_phone_input, "7"] EQ;
        PRESS("clear");
        TYPE("0000"); PRESS("select");
        ["not zero", [count zrn_phone_timers, TXT(13)], [0, ""]] EQ;
        PRESS("clear"); PRESS("clear"); TYPE("8");
        ["seconds up to 59", zrn_phone_input, "00"] EQ;
        TYPE("04");
        ["complete", SCREEN, [LOC("Timer"), "00:04", LOC("Timer_Format"), LOC("Start"), LOC("Delete")]] EQ;
        PRESS("select");
        private _time = CBA_missionTime;
        ["running", SCREEN, [LOC("Timer"), "00:04", "", LOC("Stop"), LOC("Back")]] EQ;
        uiSleep 1.6;
        ["counts down", trim TXT(12) in ["00:03", "00:02"], TXT(12)] OK;
        closeDialog 0;
        ["rings while the phone is closed", [{at_device in zrn_phone_dueAlarms}, 5] WAIT] OK;
        ["in time", abs (CBA_missionTime - _time - 4) < 0.8, CBA_missionTime - _time] OK;
        ["can be heard", [{KEYNAME in zrn_phone_ringing}, 2] WAIT] OK;
        OPEN;
        ["display", SCREEN, [LOC("Timer"), "00:00", "", LOC("Stop"), ""]] EQ;
        ["ends by itself", [{!(KEYNAME in zrn_phone_ringing) && {CBA_missionTime > _this + 18}}, 22, CBA_missionTime] WAIT] OK;
        ["still on the display", TXT(10), LOC("Timer")] EQ;
        PRESS("end");
        ["confirmed", TXT(10), LOC("MyNumber")] EQ;

        // In an application
        EXTRA(1); TYPE("0001"); PRESS("select"); PRESS("end");
        PRESS("select"); PRESS("up"); PRESS("select"); PRESS("select"); PRESS("select");
        ["Snake is running", [zrn_phone_app, zrn_phone_snakeState], ["ZRN_Snake", 2]] EQ;
        ["pauses Snake", [{zrn_phone_snakeState == 1 && {TXT(10) == LOC("Timer")}}, 4] WAIT] OK;
        PRESS("5");
        ["other keys do nothing", zrn_phone_state, "app"] EQ;
        PRESS("select");
        ["back in the game", [zrn_phone_snakeState, TXT(13), ctrlShown (DISP displayCtrl 60)], [1, LOC("Continue"), true]] EQ;
        zrn_phone_snakeState = 0;
        PRESS("end");

        // Stop
        EXTRA(1); TYPE("0001"); PRESS("select"); PRESS("select");
        ["cancelled", [count zrn_phone_timers, trim TXT(12)], [0, "__:__"]] EQ;
        PRESS("end");
        uiSleep 1.5;
        ["doesn't ring", at_device in zrn_phone_dueAlarms, false] EQ;

        // Switched off
        private _number = zrn_phone_deviceNumbers get at_device;
        EXTRA(1); TYPE("0002"); PRESS("select");
        [_number, false] call zrn_phone_fnc_setPower;
        ["off", [{zrn_phone_state == "off"}, 2] WAIT] OK;
        uiSleep 3;
        ["silent while it is off", [at_device in zrn_phone_dueAlarms, count zrn_phone_timers], [false, 0]] EQ;
        [_number] call zrn_phone_fnc_setPower;
        ["on", [{zrn_phone_state == "idle"}, 2] WAIT] OK;
        EXTRA(1); TYPE("0001"); PRESS("select");
        ["rings", [{KEYNAME in zrn_phone_ringing}, 4] WAIT] OK;
        [_number, false] call zrn_phone_fnc_setPower;
        ["switching off stops it", [{!(at_device in zrn_phone_dueAlarms) && {!(KEYNAME in zrn_phone_ringing)}}, 2] WAIT] OK;
        [_number] call zrn_phone_fnc_setPower;
        uiSleep 0.3;

        // Silent
        zrn_phone_alertSettings set [1, -1];
        EXTRA(1); TYPE("0001"); PRESS("select"); PRESS("end");
        ["shown on a silent phone", [{TXT(10) == LOC("Timer")}, 4] WAIT] OK;
        ["without a sound", KEYNAME in zrn_phone_ringing, false] EQ;
        PRESS("select");
        zrn_phone_alertSettings = +at_alerts;
    }, 120],

    ["Real time", {
        private _fnc_now = {systemTime call zrn_phone_fnc_getDate};
        zrn_phone_alertSettings = [zrn_phone_ringtones select 1, 1];
        EXTRA(2);
        isNil {
            private _before = systemTime;
            call zrn_phone_fnc_updateDisplay;
            at_clocks = [_before, trim TXT(12), systemTime];
        };
        private _clocks = at_clocks;
        ["time of the computer", (_clocks select 1) in (([_clocks select 0, _clocks select 2]) apply {
            ((_x select [3, 3]) apply {[_x, 2] call CBA_fnc_formatNumber}) joinString ":"
        }), _clocks] OK;
        ["without an alarm", [TXT(10), TXT(15), TXT(13), TXT(14)], [LOC("RealTime"), format ["%1: __:__", LOC("Alarm")], "", LOC("Back")]] EQ;
        SHOT("real_time");
        uiSleep 1.2;
        ["keeps going", trim TXT(12) != (_clocks select 1), TXT(12)] OK;

        // One minute ago is tomorrow, except for midnight
        (call _fnc_now) params ["_day", "_minute"];
        private _past = (_minute + 1439) % 1440;
        private _text = [_past] call zrn_phone_fnc_formatClock;
        private _digits = _text regexReplace [":", ""];
        TYPE(_digits);
        ["typing", SCREEN, [LOC("RealTime"), _text, LOC("Alarm_Format"), LOC("Save"), LOC("Delete")]] EQ;
        PRESS("select");
        ["set", [zrn_phone_realAlarms get "", TXT(15), TXT(13)], [[_day + parseNumber (_past < _minute), _past], format ["%1: %2", LOC("Alarm"), _text], LOC("Delete")]] EQ;
        ["saved", profileNamespace getVariable ["zrn_phone_realAlarm", []], zrn_phone_realAlarms get ""] EQ;
        SHOT("real_alarm");
        PRESS("clear");
        ["in the folder", TXT(15), _text] EQ;
        zrn_phone_realAlarms = createHashMap;
        call zrn_phone_fnc_loadRealAlarm;
        ["loaded in the next mission", zrn_phone_realAlarms get "", profileNamespace getVariable "zrn_phone_realAlarm"] EQ;
        PRESS("select"); PRESS("select");
        ["deleted", [count zrn_phone_realAlarms, profileNamespace getVariable "zrn_phone_realAlarm", TXT(13)], [0, [], ""]] EQ;
        PRESS("end");

        at_files = [];
        private _eh = ["zrn_phone_startRinging", {at_files pushBack ((_this select 2) splitString "\/" select -1)}] call CBA_fnc_addEventHandler;
        [call _fnc_now] call zrn_phone_fnc_setRealAlarm;
        ["rings", [{at_device in zrn_phone_dueAlarms && {KEYNAME in zrn_phone_ringing}}, 3] WAIT] OK;
        ["own sound", at_files, ["alarm_clock.wss"]] EQ;
        ["sound exists", fileExists "z\zrn\addons\phone\data\sounds\alarm_clock.wss"] OK;
        SHOT("real_rings");
        ["title", [TXT(10), TXT(13)], [LOC("RealTime"), LOC("Stop")]] EQ;
        ["only once", [count zrn_phone_realAlarms, profileNamespace getVariable "zrn_phone_realAlarm"], [0, []]] EQ;
        PRESS("select");

        // Another alarm comes first
        at_files = [];
        [at_device, "Alarm", "06:30"] call zrn_phone_fnc_startAlarm;
        ["normal alarm uses the ringtone", at_files, [(getText (configFile >> "ZRN_Phone_Ringtones" >> (zrn_phone_ringtones select 1) >> "sound") splitString "\/") select -1]] EQ;
        ["zrn_phone_startRinging", _eh] call CBA_fnc_removeEventHandler;
        [call _fnc_now] call zrn_phone_fnc_setRealAlarm;
        uiSleep 1.2;
        ["waits for the other alarm", [TXT(10), count zrn_phone_realAlarms], ["Alarm", 1]] EQ;
        PRESS("select");
        ["rings afterwards", [{TXT(10) == LOC("RealTime")}, 3] WAIT] OK;
        PRESS("select");

        // Without a phone
        private _number = zrn_phone_deviceNumbers get at_device;
        [_number, false] call zrn_phone_fnc_setPower;
        ["off", [{zrn_phone_state == "off"}, 2] WAIT] OK;
        [call _fnc_now] call zrn_phone_fnc_setRealAlarm;
        uiSleep 1.2;
        ["waits", [count zrn_phone_realAlarms, at_device in zrn_phone_dueAlarms], [1, false]] EQ;
        [_number] call zrn_phone_fnc_setPower;
        ["rings once the phone is on", [{at_device in zrn_phone_dueAlarms}, 3] WAIT] OK;
        PRESS("select");
        (call _fnc_now) params ["_newDay", "_newMinute"];
        [[_newDay - 1, _newMinute]] call zrn_phone_fnc_setRealAlarm;
        ["too late", [{count zrn_phone_realAlarms == 0}, 2] WAIT] OK;
        uiSleep 0.6;
        ["doesn't ring", at_device in zrn_phone_dueAlarms, false] EQ;
        zrn_phone_alertSettings = +at_alerts;
    }, 60],

    ["Folder for explosives", {
        PRESS("end"); PRESS("select"); PRESS("select");
        ["no folder without explosives", (zrn_phone_entries select 0) select 0, LOC("NewContact")] EQ;
        private _explosive = createVehicle ["Land_HelipadEmpty_F", getPosATL player, [], 0, "CAN_COLLIDE"];
        private _cellphones = missionNamespace getVariable ["ace_explosives_cellphoneIEDs", createHashMap];
        ace_explosives_cellphoneIEDs = createHashMapFromArray [["1111", [_explosive, "", ""]], ["2222", [objNull, "", ""]]];
        player setVariable ["ace_explosives_speedDial", [["IED 1", "1111"], ["IED 2", "2222"]]]; call zrn_phone_fnc_storeExplosives;
        PRESS("clear"); PRESS("select");
        ["at the top, without detonated ones", (zrn_phone_entries select [0, 2]) apply {_x select 0}, [format ["%1 (1)", LOC("Explosives")], LOC("NewContact")]] EQ;
        SHOT("explosives_folder");
        PRESS("call");
        ["folder is open", [zrn_phone_state, zrn_phone_list, zrn_phone_entries apply {_x select 0}, TXT(10), TXT(13)], ["list", "explosives", ["IED 1"], format ["%1 1/1", LOC("Explosives")], LOC("Key_Call")]] EQ;
        SHOT("explosives_list");
        PRESS("clear");
        ["back in the contacts", [zrn_phone_list, zrn_phone_index], ["contacts", 0]] EQ;
        PRESS("down"); PRESS("select");
        ["new contact", zrn_phone_state, "text"] EQ;
        PRESS("clear");
        ["back at new contact", [zrn_phone_list, zrn_phone_index], ["contacts", 1]] EQ;
        PRESS("end"); PRESS("down");
        ["also in the quick list", [zrn_phone_list, (zrn_phone_entries select 0) select 0], ["quick", "IED 1"]] EQ;
        PRESS("end");
        deleteVehicle _explosive;
        ace_explosives_cellphoneIEDs = _cellphones;
    }, 40],

    // Own test, so that it also runs if another one was aborted
    ["Clean up", {
        closeDialog 0;
        zrn_phone_alertSettings = at_alerts;
        [at_realAlarm] call zrn_phone_fnc_setRealAlarm;
        zrn_phone_dueAlarms = createHashMap; zrn_phone_alarms = createHashMap; zrn_phone_timers = createHashMap;
        player setVariable ["ace_explosives_speedDial", at_speedDial];
        ["same settings", zrn_phone_alertSettings, profileNamespace getVariable ["zrn_phone_alertSettings", at_alerts]] EQ;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
    }]
]
