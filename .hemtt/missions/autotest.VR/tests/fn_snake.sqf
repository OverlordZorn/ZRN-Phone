// Snake on the phone
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define PRESS(KEY) [KEY] call zrn_phone_fnc_pressKey; [KEY] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define SHOT(NAME) diag_log text format ["[SHOT] %1", NAME]; uiSleep 2.5
// One step by hand, the steps of the game itself are ignored afterwards
#define FREEZE zrn_phone_snakeID = zrn_phone_snakeID + 1
#define STEP FREEZE; zrn_phone_snakeID call zrn_phone_fnc_stepSnake
#define KEYDOWN(DIK) ([DISP, DIK] call zrn_phone_fnc_onKeyDown)
#define GROUP (DISP displayCtrl 60)
#define PARTS ((GROUP getVariable ["zrn_phone_parts", []]) select {ctrlShown _x})
#define OPEN isNil {[at_device] call zrn_phone_fnc_openPhone}
#define MENU_SNAKE PRESS("select"); PRESS("up"); PRESS("select"); PRESS("select")

[
    ["Open and start", {
        player allowDamage false;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
        at_best = zrn_phone_snakeBest;
        at_alerts = +zrn_phone_alertSettings;
        zrn_phone_snakeBest = 3;
        zrn_phone_snakeState = 0;
        zrn_phone_unread = createHashMap;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        at_device = PHONES param [0, ""];
        OPEN;
        ["hidden on the start screen", ctrlShown GROUP, false] EQ;
        PRESS("select"); PRESS("up");
        ["apps", [zrn_phone_index, (zrn_phone_entries select zrn_phone_index) select 0, TXT(15)], [5, localize "STR_ZRN_Phone_Apps", ""]] EQ;
        PRESS("select");
        ["in the folder", [zrn_phone_list, TXT(10), TXT(30), TXT(15)], ["apps", format ["%1 1/4", localize "STR_ZRN_Phone_Apps"], localize "STR_ZRN_Phone_Snake", format ["%1: 3", localize "STR_ZRN_Phone_Snake_Best"]]] EQ;
        SHOT("snake_menu");
        PRESS("select");
        ["title", [zrn_phone_state, TXT(10), trim TXT(12), TXT(13), TXT(14)], ["app", localize "STR_ZRN_Phone_Snake", format ["%1: 3", localize "STR_ZRN_Phone_Snake_Best"], localize "STR_ZRN_Phone_Snake_NewGame", localize "STR_ZRN_Phone_Back"]] EQ;
        ["empty field", [ctrlShown GROUP, count PARTS], [true, 0]] EQ;
        SHOT("snake_title");
        PRESS("select");
        ["started", [zrn_phone_snakeState, count zrn_phone_snake, TXT(10), trim TXT(12), TXT(13)], [2, 4, format ["%1: 0", localize "STR_ZRN_Phone_Snake"], "", localize "STR_ZRN_Phone_Snake_Pause"]] EQ;
        ["food is not on the snake", !(zrn_phone_snakeFood in zrn_phone_snake) && {zrn_phone_snakeFood >= 0} && {zrn_phone_snakeFood < 180}, zrn_phone_snakeFood] OK;
        ["snake and food are drawn", count PARTS, 5] EQ;
        zrn_phone_snakeFood = 0;
        private _head = zrn_phone_snake select 0;
        private _time = time;
        ["moves by itself", [{(zrn_phone_snake select 0) >= _this + 3}, 3, _head] WAIT, zrn_phone_snake] OK;
        ["in the right speed", abs ((time - _time) - 0.9) < 0.3, time - _time] OK;
        FREEZE;
    }, 60],

    ["Steer", {
        isNil {
            zrn_phone_snake = [84, 83, 82, 81]; zrn_phone_snakeDirection = [1, 0]; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 0;
            PRESS("4");
            at_back = +zrn_phone_snakeTurns;
            PRESS("2"); PRESS("4"); PRESS("8");
            at_turns = +zrn_phone_snakeTurns;
            STEP; at_1 = +zrn_phone_snake;
            STEP; at_2 = +zrn_phone_snake;
            PRESS("8"); STEP; at_3 = +zrn_phone_snake;
            PRESS("6"); STEP; at_4 = +zrn_phone_snake;
            FREEZE;
        };
        ["can't turn around", at_back, []] EQ;
        ["two turns ahead", at_turns, [[0, -1], [-1, 0]]] EQ;
        ["up", at_1, [64, 84, 83, 82]] EQ;
        ["left", at_2, [63, 64, 84, 83]] EQ;
        // The end of the snake has just left the cell
        ["down into the end", [at_3, zrn_phone_snakeState], [[83, 63, 64, 84], 2]] EQ;
        ["right into the end", at_4, [84, 83, 63, 64]] EQ;

        // Arrow keys and numpad
        private _fnc_key = {
            params ["_dik", "_direction"];
            isNil {
                zrn_phone_snakeTurns = [];
                zrn_phone_snakeDirection = _direction;
                zrn_phone_keysDown = [];
                at_handled = KEYDOWN(_dik);
            };
            [at_handled, zrn_phone_snakeTurns param [0, []]]
        };
        ["keyboard", [[0xC8, [1, 0]], [0xD0, [1, 0]], [0xCB, [0, 1]], [0xCD, [0, 1]], [0x48, [1, 0]], [0x50, [1, 0]], [0x4B, [0, 1]], [0x4D, [0, 1]], [0x03, [1, 0]], [0x09, [1, 0]]] apply {_x call _fnc_key}, [
            [true, [0, -1]], [true, [0, 1]], [true, [-1, 0]], [true, [1, 0]],
            [true, [0, -1]], [true, [0, 1]], [true, [-1, 0]], [true, [1, 0]],
            [true, [0, -1]], [true, [0, 1]]
        ]] EQ;
        isNil {
            zrn_phone_snakeTurns = []; zrn_phone_snakeDirection = [1, 0]; zrn_phone_keysDown = [0xC8];
            [DISP, 0xC8] call zrn_phone_fnc_onKeyDown;
            at_held = +zrn_phone_snakeTurns;
            zrn_phone_keysDown = [];
        };
        ["holding a key does nothing", at_held, []] EQ;
        ["still playing", [zrn_phone_state, zrn_phone_snakeState], ["app", 2]] EQ;
    }, 30],

    ["Eat, walls and result", {
        isNil {
            zrn_phone_snake = [84, 83, 82, 81]; zrn_phone_snakeDirection = [1, 0]; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 85;
            STEP; FREEZE;
        };
        ["grows", zrn_phone_snake, [85, 84, 83, 82, 81]] EQ;
        ["new food", zrn_phone_snakeFood != 85 && {!(zrn_phone_snakeFood in zrn_phone_snake)}, zrn_phone_snakeFood] OK;
        ["score", TXT(10), format ["%1: 1", localize "STR_ZRN_Phone_Snake"]] EQ;

        // [snake, direction]
        private _fnc_step = {
            params ["_snake", "_direction"];
            isNil {
                zrn_phone_snake = _snake; zrn_phone_snakeDirection = _direction; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 179; zrn_phone_snakeState = 2;
                STEP; FREEZE;
            };
            zrn_phone_snakeState
        };
        ["walls", [
            [[19, 18, 17, 16], [1, 0]], [[20, 21, 22, 23], [-1, 0]], [[5, 25, 45, 65], [0, -1]], [[165, 145, 125, 105], [0, 1]]
        ] apply {_x call _fnc_step}, [0, 0, 0, 0]] EQ;
        ["next to the walls", [
            [[18, 17, 16, 15], [1, 0]], [[21, 22, 23, 24], [-1, 0]], [[25, 45, 65, 85], [0, -1]], [[145, 125, 105, 85], [0, 1]]
        ] apply {_x call _fnc_step}, [2, 2, 2, 2]] EQ;
        ["best result stays", zrn_phone_snakeBest, 3] EQ;
        isNil {
            zrn_phone_snake = [84, 83, 82, 81, 80, 100, 101]; zrn_phone_snakeDirection = [1, 0]; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 85; zrn_phone_snakeState = 2;
            STEP; FREEZE;
        };
        ["new best result while playing", [zrn_phone_snakeState, zrn_phone_snakeBest], [2, 4]] EQ;
        ["into itself", [[84, 64, 65, 85, 105, 104, 103, 83], [1, 0]] call _fnc_step, 0] EQ;
        ["saved", profileNamespace getVariable "zrn_phone_snakeBest", 4] EQ;
        ["game over", [TXT(10), TXT(13)], [format ["%1: 4", localize "STR_ZRN_Phone_Snake_Over"], localize "STR_ZRN_Phone_Snake_NewGame"]] EQ;
        SHOT("snake_over");
        PRESS("select");
        ["new game", [zrn_phone_snakeState, count zrn_phone_snake], [2, 4]] EQ;
        ["old parts are hidden", count PARTS, 5] EQ;

        // The last free cell
        isNil {
            private _snake = [];
            for "_y" from 0 to 8 do {
                private _row = [];
                for "_x" from 0 to 19 do {_row pushBack (_y * 20 + _x)};
                if (_y % 2 == 1) then {reverse _row};
                _snake append _row;
            };
            _snake deleteAt 0;
            zrn_phone_snake = _snake; zrn_phone_snakeDirection = [-1, 0]; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 0; zrn_phone_snakeState = 2;
            at_start = diag_tickTime;
            STEP; FREEZE;
            at_duration = diag_tickTime - at_start;
        };
        ["everything is full", [zrn_phone_snakeState, count zrn_phone_snake, zrn_phone_snakeFood, count PARTS], [0, 180, -1, 180]] EQ;
        [format ["longest step: %1 ms", at_duration * 1000]] call autotest_fnc_log;
        SHOT("snake_full");
    }, 60],

    ["Pause and continue", {
        PRESS("select");
        isNil {zrn_phone_snakeFood = 0; PRESS("select")};
        ["paused", [zrn_phone_snakeState, TXT(10), TXT(13)], [1, format ["%1: 0", localize "STR_ZRN_Phone_Snake_Pause"], localize "STR_ZRN_Phone_Continue"]] EQ;
        private _snake = +zrn_phone_snake;
        uiSleep 1;
        ["doesn't move", zrn_phone_snake, _snake] EQ;
        isNil {PRESS("select"); PRESS("select"); PRESS("select")};
        private _time = time;
        ["continues", [{(zrn_phone_snake select 0) >= _this + 2}, 3, _snake select 0] WAIT] OK;
        ["not faster than before", time - _time > 0.45, time - _time] OK;

        // Other screens
        PRESS("clear");
        ["back in the folder", [zrn_phone_state, zrn_phone_list, zrn_phone_app, ctrlShown GROUP], ["list", "apps", "", false]] EQ;
        PRESS("select");
        uiSleep 0.5;
        _snake = +zrn_phone_snake;
        PRESS("select");
        ["same game", [zrn_phone_snakeState, zrn_phone_snake], [1, _snake]] EQ;
        PRESS("select");
        PRESS("end");
        ["start screen", zrn_phone_state, "idle"] EQ;
        MENU_SNAKE;
        ["paused right away", zrn_phone_snakeState, 1] EQ;
        PRESS("select");
        closeDialog 0;
        uiSleep 0.5;
        ["paused by closing", zrn_phone_snakeState, 1] EQ;
        OPEN;
        MENU_SNAKE;
        ["still the same game", [zrn_phone_state, count zrn_phone_snake], ["app", 4]] EQ;

        // Call
        isNil {
            zrn_phone_snake = [84, 83, 82, 81]; zrn_phone_snakeDirection = [1, 0]; zrn_phone_snakeTurns = []; zrn_phone_snakeFood = 0;
            PRESS("select");
        };
        zrn_phone_incoming set [at_device, ["12345678", 1e6]];
        ["call pauses", [{zrn_phone_snakeState == 1}, 1] WAIT] OK;
        ["caller", [TXT(10), trim TXT(12), TXT(13), TXT(14), ctrlShown GROUP], [localize "STR_ZRN_Phone_IncomingCall", "12345678" call zrn_phone_fnc_getName, localize "STR_ZRN_Phone_Silence", localize "STR_ZRN_Phone_Back", false]] EQ;
        SHOT("snake_call");
        PRESS("select");
        ["silenced", [at_device in zrn_phone_incoming, zrn_phone_snakeState, TXT(13)], [false, 1, localize "STR_ZRN_Phone_Continue"]] EQ;
        zrn_phone_ringingStopped deleteAt at_device;
        isNil {PRESS("call")};
        ["call key continues", zrn_phone_snakeState, 2] EQ;

        // Switched off
        [at_device call {zrn_phone_deviceNumbers get _this}, false] call zrn_phone_fnc_setPower;
        ["off", [{zrn_phone_state == "off" && {!ctrlShown GROUP}}, 2] WAIT] OK;
        uiSleep 0.5;
        ["paused by switching off", zrn_phone_snakeState, 1] EQ;
        [zrn_phone_deviceNumbers get at_device] call zrn_phone_fnc_setPower;
        uiSleep 0.3;
        closeDialog 0;
    }, 60],

    // Own test, so that it also runs if another one was aborted
    ["Restore the result of the player", {
        closeDialog 0;
        FREEZE;
        zrn_phone_snakeState = 0;
        zrn_phone_snakeBest = at_best;
        profileNamespace setVariable ["zrn_phone_snakeBest", at_best];
        saveProfileNamespace;
        ["restored", [zrn_phone_snakeBest, zrn_phone_alertSettings], [at_best, at_alerts]] EQ;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
    }]
]
