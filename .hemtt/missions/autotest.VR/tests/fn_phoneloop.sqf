// Repeats "Phone from another mission", which failed once: the player had two phones instead of one.
// Alone (-Suite phoneloop) 50 rounds each, in a full run only 3
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define INVENTORY (findDisplay 602)

at_loop_rounds = [3, 50] select (fileExists "suites.txt" && {"phoneloop" in loadFile "suites.txt"});

// 0: inventory closed, 1: open all the time, 2: opened right before the phones are removed
at_loop = {
    params ["_mode"];

    player allowDamage false;
    player setVariable ["zrn_phone_number", nil, true];
    private _foreign = "ZRN_Phone_999";
    private _failed = [];
    private _done = 0;
    private _opened = 0;

    for "_i" from 1 to at_loop_rounds do {
        {player removeItem _x} forEach PHONES;
        uiSleep 0.3;

        if (_mode == 1 && {isNull INVENTORY}) then {
            player action ["Gear", objNull];
            [{!isNull INVENTORY}, 3] WAIT;
        };

        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        private _isReady = [{count zrn_phone_carried == 2}, 10] WAIT;
        private _personal = ((zrn_phone_sims getOrDefault [zrn_phone_personalNumbers getOrDefault [getPlayerUID player, ""], createHashMap]) getOrDefault ["device", ""]);
        private _before = PHONES;

        if (_mode == 2) then {
            player action ["Gear", objNull];
            uiSleep random 0.6;
        };

        private _frame = diag_frameNo;
        {player removeItem _x} forEach PHONES;
        private _left = PHONES;
        uiSleep 0.5;
        private _later = PHONES;
        player addItem _foreign;
        [{_this in zrn_phone_carried}, 5, _personal] WAIT;
        uiSleep 0.3;
        private _after = PHONES;
        _done = _done + 1;

        // Mode 2 opens it at any time until now
        if (!isNull INVENTORY) then {_opened = _opened + 1};

        if (!_isReady || {_after isNotEqualTo [_personal]}) then {
            _failed pushBack _i;
            [format ["round %1, frame %2: ready %3, personal %4, before %5, right after removing %6, later %7, at the end %8, inventory open %9", _i, _frame, _isReady, _personal, _before, _left, _later, _after, !isNull INVENTORY]] call autotest_fnc_log;
        };

        if (_mode == 2) then {
            closeDialog 0;
            INVENTORY closeDisplay 0;
            uiSleep 0.1;
        };
    };

    INVENTORY closeDisplay 0;
    [format ["%1 rounds, inventory was open in %2, failed: %3", _done, _opened, _failed]] call autotest_fnc_log;
    if (_mode > 0) then {["inventory was open", _opened > 0] OK};
    ["always one phone", _failed, []] EQ;
    {player removeItem _x} forEach PHONES;
    uiSleep 0.5;
};

[
    ["One phone each time", {[0] call at_loop}, 240],
    ["One phone each time with an open inventory", {[1] call at_loop}, 240],
    ["One phone each time while opening the inventory", {[2] call at_loop}, 240]
]
