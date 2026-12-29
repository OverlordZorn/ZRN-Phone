// Needs no sound output: tools\autotest.ps1 default silent -Suite blockold
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define CLEAN {player removeItem _x} forEach PHONES; player setVariable ["zrn_phone_number", nil, true]; uiSleep 0.5
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define LOC(KEY) (localize ("STR_ZRN_Phone_" + KEY))
#define PRESS(KEY) isNil {[KEY] call zrn_phone_fnc_pressKey}; uiSleep 0.15
#define OWN (zrn_phone_personalNumbers getOrDefault [getPlayerUID player, ""])
#define DEV(NUMBER) ((zrn_phone_sims get NUMBER) get "device")
#define CARRIED(DEVICE,INDEX) ((zrn_phone_carried getOrDefault [DEVICE, ["?", [], [], [], false, false, -1, []]]) select INDEX)

[
    ["Setup", {
        player allowDamage false;
        enableTeamSwitch false;
        zrn_phone_pingInterval = 0;
        at_mode = zrn_phone_numberMode;
        ["personal by default", zrn_phone_numberMode, 0] EQ;
        at_speedDial = player getVariable ["ace_explosives_speedDial", []];
        player setVariable ["ace_explosives_speedDial", []];
        at_contactsBefore = +zrn_phone_contacts;
        // Contact on the card, only in memory
        zrn_phone_contacts = [["Karte", "4713"]];
        CLEAN;
        // Nothing left from other suites, the number keeps everything
        {_y set ["contacts", []]; _y set ["explosives", []]} forEach zrn_phone_sims;
        zrn_phone_blockedDevices = createHashMap;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 20] WAIT] OK;
        at_n1 = OWN;
        at_d1 = DEV(at_n1);
        ["personal phone", PHONES, [at_d1]] EQ;
        ["second unit", !isNull at_other && {alive at_other}] OK;

        // Something to keep
        [at_n1, "4711", "Hallo", 1] call zrn_phone_fnc_addMessage;
        ["own phone from the start", CARRIED(at_d1,4)] OK;
        ["contact of the card", CARRIED(at_d1,3), [["Karte", "4713"]]] EQ;
        [at_d1, "Funk", "4712", false] call zrn_phone_fnc_setContact;
        player setVariable ["ace_explosives_speedDial", [["IED 7", "7777"]]];
        call zrn_phone_fnc_storeExplosives;
        uiSleep 0.3;
        ["explosives are on the server", (zrn_phone_sims get at_n1) get "explosives", [["IED 7", "7777"]]] EQ;
        call zrn_phone_fnc_storeExplosives;
        ["only once", count CARRIED(at_d1,7), 1] EQ;
    }, 40],

    ["A second phone has another number", {
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 2}, 10] WAIT] OK;
        ["own one is the same", DEV(at_n1), at_d1] EQ;
        ["nothing is blocked", count zrn_phone_blockedDevices, 0] EQ;
        CLEAN;
    }, 30],

    ["The same phone if the old one is gone", {
        player addItem "ZRN_Phone";
        ["ready", [{at_d1 in zrn_phone_carried}, 10] WAIT] OK;
        ["messages", count CARRIED(at_d1,2) > 0] OK;
        CLEAN;
    }, 30],

    ["Number moves if the old phone still exists", {
        at_other addItem at_d1;
        [at_n1, false] call zrn_phone_fnc_setPower;
        // Like after respawning
        (zrn_phone_sims get at_n1) set ["unit", objNull];
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        at_d2 = DEV(at_n1);
        ["new phone", at_d2 != at_d1 && {PHONES isEqualTo [at_d2]}, [at_d1, at_d2, PHONES]] OK;
        ["same number", CARRIED(at_d2,0), at_n1] EQ;
        ["switched on", CARRIED(at_d2,5)] OK;
        ["old one is where it was", at_d1 in (items at_other)] OK;
        ["old one is blocked", [at_d1 in zrn_phone_blockedDevices, at_d1 in zrn_phone_deviceNumbers], [true, false]] EQ;
        ["message moved", (CARRIED(at_d2,2)) findIf {(_x select 2) == "Hallo"} != -1] OK;
        ["contacts moved", ["4712", "4713"] - (CARRIED(at_d2,3) apply {_x select 1}), []] EQ;
        ["explosives moved", CARRIED(at_d2,7), [["IED 7", "7777"]]] EQ;
        at_other removeItem at_d1;
        CLEAN;
    }, 40],

    ["Phone with a blocked SIM card", {
        player addItem at_d1;
        ["ready", [{at_d1 in zrn_phone_carried}, 10] WAIT] OK;
        ["still the blocked one", PHONES, [at_d1]] EQ;
        ["no number, not own, off, no reception", [CARRIED(at_d1,0), CARRIED(at_d1,4), CARRIED(at_d1,5), CARRIED(at_d1,6)], ["", false, false, 0]] EQ;
        ["message is still there", (CARRIED(at_d1,2)) findIf {(_x select 2) == "Hallo"} != -1] OK;
        ["only the contact of the phone", ["4712", "4713"] apply {private _n = _x; (CARRIED(at_d1,3)) findIf {(_x select 1) == _n} != -1}, [true, false]] EQ;
        ["explosives are still there", CARRIED(at_d1,7), [["IED 7", "7777"]]] EQ;
        ["zrn_phone_requestPower", [at_d1, true]] call CBA_fnc_serverEvent;
        ["can be switched on", [{CARRIED(at_d1,5)}, 3] WAIT] OK;

        isNil {[at_d1] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        zrn_phone_unread deleteAt at_d1;
        {_x set [4, 1]} forEach CARRIED(at_d1,2);
        call zrn_phone_fnc_updateDisplay;
        ["display", [TXT(10), TXT(12)], [LOC("SimBlocked"), LOC("NoNetwork")]] EQ;
        zrn_phone_input = "4712";
        isNil {call zrn_phone_fnc_startCall};
        ["call fails", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["no network", TXT(12), LOC("NoNetwork")] EQ;
        PRESS("clear");
        ["zrn_phone_submitMessage", [player, at_d1, "4712", "geht nicht"]] call CBA_fnc_serverEvent;
        uiSleep 2;
        ["message isn't sent", ((zrn_phone_blockedDevices get at_d1) get "messages") findIf {(_x select 2) == "geht nicht"}, -1] EQ;
        ["zrn_phone_setContact", [player, at_d1, "Neu", "4714", true]] call CBA_fnc_serverEvent;
        ["contacts can still be saved", [{(CARRIED(at_d1,3)) findIf {(_x select 1) == "4714"} != -1}, 3] WAIT] OK;
        ["not on the moved number", ((zrn_phone_sims get at_n1) get "contacts") findIf {(_x select 1) == "4714"}, -1] EQ;
        ["unit has no number", [player] call zrn_phone_fnc_getNumber, ""] EQ;
        closeDialog 0;
        ["interaction", count ([player] call zrn_phone_fnc_addPhoneActions), 1] EQ;
        CLEAN;
    }, 60],

    ["Own phone in a saved loadout", {
        // The current one is on the corpse, the loadout has a copy of it
        at_other addItem at_d2;
        (zrn_phone_sims get at_n1) set ["unit", objNull];
        player addItem at_d2;
        ["ready", [{count zrn_phone_carried == 1 && {!(at_d2 in zrn_phone_carried)}}, 10] WAIT] OK;
        at_d3 = DEV(at_n1);
        ["new phone with the number", [PHONES, CARRIED(at_d3,0)], [[at_d3], at_n1]] EQ;
        ["the one of the corpse is blocked", at_d2 in zrn_phone_blockedDevices] OK;
        CLEAN;
        // An older loadout has one that is already blocked
        at_other addItem at_d3;
        (zrn_phone_sims get at_n1) set ["unit", objNull];
        player addItem at_d1;
        ["ready", [{count zrn_phone_carried == 1 && {!(at_d1 in zrn_phone_carried)}}, 10] WAIT] OK;
        ["number again", CARRIED(DEV(at_n1),0), at_n1] EQ;
        ["blocked", at_d3 in zrn_phone_blockedDevices] OK;
        // Somebody takes the old one from the corpse, now that the unit has its own phone
        player addItem at_d2;
        ["ready", [{at_d2 in zrn_phone_carried}, 10] WAIT] OK;
        ["stays blocked", CARRIED(at_d2,0), ""] EQ;
        ["phone with the number is first", (player call zrn_phone_fnc_getPhones) select 0, DEV(at_n1)] EQ;
        at_other removeItem at_d2; at_other removeItem at_d3;
        CLEAN;
    }, 60],

    ["Blocked while somebody uses it", {
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        private _old = DEV(at_n1);
        isNil {[_old] call zrn_phone_fnc_openPhone};
        ["open", [{!isNull DISP}, 3] WAIT] OK;
        [at_n1, "HQ", "", "Hallo"] call zrn_phone_fnc_callPhone;
        ["rings", [{_this in zrn_phone_incoming}, 10, _old] WAIT] OK;
        PRESS("select");
        ["talking", [{zrn_phone_state == "talking"}, 5] WAIT] OK;
        private _new = [at_n1] call zrn_phone_fnc_moveNumber;
        ["blocked", [{CARRIED(_this,0) == ""}, 3, _old] WAIT] OK;
        uiSleep 0.5;
        ["conversation is over", [zrn_phone_conversation, count zrn_phone_conversations, zrn_phone_state], [[], 0, "idle"]] EQ;
        ["no sound", _old in zrn_phone_ringing, false] EQ;
        ["another phone", _new != _old && {_new == DEV(at_n1)}] OK;
        closeDialog 0;
        CLEAN;
    }, 40],

    ["Lent phone", {
        // The player is alive, but has given the phone away
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        private _old = DEV(at_n1);
        at_other addItem _old;
        CLEAN;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        ["number moves as well", [_old in zrn_phone_blockedDevices, CARRIED(DEV(at_n1),0)], [true, at_n1]] EQ;
        at_other removeItem _old;
        CLEAN;
        // Switched units, the old one is alive and keeps it
        _old = DEV(at_n1);
        at_other addItem _old;
        (zrn_phone_sims get at_n1) set ["unit", at_other];
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        ["old unit keeps the number", DEV(at_n1), _old] EQ;
        ["another number", CARRIED((PHONES select 0),0) in ["", at_n1], false] EQ;
        at_other removeItem _old;
        CLEAN;
        {_y set ["holder", objNull]} forEach zrn_phone_sims;
    }, 60],

    ["Random numbers", {
        zrn_phone_numberMode = 1;
        (zrn_phone_sims get at_n1) set ["unit", objNull];
        private _old = DEV(at_n1);
        at_other addItem _old;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 10] WAIT] OK;
        ["new number", OWN != at_n1 && {CARRIED(DEV(OWN),0) == OWN}] OK;
        ["old phone keeps its one", DEV(at_n1), _old] EQ;
        ["new phone is empty", CARRIED(DEV(OWN),2), []] EQ;
        at_other removeItem _old;
        CLEAN;
        // Set by the mission, so it moves in this mode as well
        player setVariable ["zrn_phone_number", "5550199", true];
        player addItem "ZRN_Phone";
        ["ready", [{([player] call zrn_phone_fnc_getNumber) == "5550199"}, 10] WAIT] OK;
        _old = DEV("5550199");
        {player removeItem _x} forEach PHONES;
        at_other addItem _old;
        (zrn_phone_sims get "5550199") set ["unit", objNull];
        uiSleep 0.5;
        player addItem "ZRN_Phone";
        ["ready", [{([player] call zrn_phone_fnc_getNumber) == "5550199"}, 10] WAIT] OK;
        ["number of the mission moves", _old in zrn_phone_blockedDevices] OK;
        at_other removeItem _old;
        CLEAN;
        zrn_phone_numberMode = at_mode;
    }, 60],

    ["Blocked phones are used again if there are no others", {
        private _deviceNumbers = zrn_phone_deviceNumbers;
        private _blocked = zrn_phone_blockedDevices;
        private _count = zrn_phone_deviceCount;
        zrn_phone_deviceNumbers = createHashMap;
        zrn_phone_blockedDevices = createHashMap;
        for "_i" from 1 to 999 do {if !(_i in [500, 501]) then {zrn_phone_deviceNumbers set [format ["ZRN_Phone_%1", _i], "0"]}}; // Other suites have not used these two
        zrn_phone_blockedDevices set ["ZRN_Phone_500", createHashMap];
        zrn_phone_blockedDevices set ["ZRN_Phone_501", createHashMap];
        at_other addItem "ZRN_Phone_500";
        ["the one that is gone", ["5550000"] call zrn_phone_fnc_createDevice, "ZRN_Phone_501"] EQ;
        ["then none", ["5550001"] call zrn_phone_fnc_createDevice, ""] EQ;
        ["the other one stays", keys zrn_phone_blockedDevices, ["ZRN_Phone_500"]] EQ;
        at_other removeItem "ZRN_Phone_500";
        zrn_phone_sims deleteAt "5550000";
        zrn_phone_deviceNumbers = _deviceNumbers;
        zrn_phone_blockedDevices = _blocked;
        zrn_phone_deviceCount = _count;
    }],

    ["Clean up", {
        closeDialog 0;
        zrn_phone_numberMode = at_mode;
        player setVariable ["ace_explosives_speedDial", at_speedDial];
        CLEAN;
        ["contacts of the card are the same", zrn_phone_contacts, [["Karte", "4713"]]] EQ;
        zrn_phone_contacts = at_contactsBefore;
        profileNamespace setVariable ["zrn_phone_deviceCount", zrn_phone_deviceCount];
    }]
]
