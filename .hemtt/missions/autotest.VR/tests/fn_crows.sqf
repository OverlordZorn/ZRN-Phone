// Tracking phones with Crows Electronic Warfare. Needs the launch profile "crows", otherwise it is skipped
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define SIGNALS (crowsEW_spectrum_beacons select {(_x select 3) == "phone"})

[
    ["Phones as signals", {
        if !(isClass (configFile >> "CfgPatches" >> "crowsEW_spectrum")) exitWith {
            ["Crows Electronic Warfare is not loaded"] call autotest_fnc_skip;
        };

        player allowDamage false;
        zrn_phone_deliveryTime = 0;
        zrn_phone_pingInterval = 0;
        ["compat is loaded", isClass (configFile >> "CfgPatches" >> "zrn_phone_crows_ew")] OK;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 2}, 15] WAIT] OK;
        PHONES params [["_p1", ""], ["_p2", ""]];
        private _n1 = zrn_phone_deviceNumbers get _p1;
        private _n2 = zrn_phone_deviceNumbers get _p2;
        private _fnc_frequency = {890 + 0.025 * parseNumber (_this select [10])};
        ["no signal", [{SIGNALS isEqualTo []}, 6] WAIT] OK;

        ["zrn_phone_dial", [player, _p1, _n2]] call CBA_fnc_serverEvent;
        uiSleep 0.5;
        ["both phones", count SIGNALS, 2] EQ;
        ["unit and range", SIGNALS apply {[_x select 0, _x select 2]}, [[player, zrn_phone_crowsRange], [player, zrn_phone_crowsRange]]] EQ;
        ["own frequencies", (SIGNALS apply {round ((_x select 1) * 1000)}) - ([_p1, _p2] apply {round ((_x call _fnc_frequency) * 1000)}), []] EQ;
        ["experimental antenna", SIGNALS apply {[_x select 1] call crowsEW_spectrum_fnc_getAntennaFromFrequency}, [[2], [2]]] EQ;
        ["zrn_phone_hangUp", [player]] call CBA_fnc_serverEvent;
        ["gone after the call", [{SIGNALS isEqualTo []}, 3] WAIT] OK;

        // The second signal must survive the end of the first one
        [_n1] call zrn_phone_fnc_transmit;
        uiSleep 2;
        [_n2] call zrn_phone_fnc_transmit;
        uiSleep 1.8;
        ["other phone is still visible", SIGNALS apply {round ((_x select 1) * 1000)}, [round ((_p2 call _fnc_frequency) * 1000)]] EQ;
        ["then nothing", [{SIGNALS isEqualTo []}, 5] WAIT] OK;

        zrn_phone_crowsRange = 0;
        [_n1] call zrn_phone_fnc_transmit;
        uiSleep 0.5;
        ["disabled", SIGNALS, []] EQ;
        zrn_phone_crowsRange = 3000;
        {player removeItem _x} forEach PHONES;
    }, 60]
]
