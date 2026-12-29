#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define PRESS(KEY) [KEY] call zrn_phone_fnc_pressKey; [KEY] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey
#define TYPE(NUM) {PRESS(_x)} forEach (NUM splitString "")
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define LOC(KEY) (localize ("STR_ZRN_Phone_" + KEY))
#define OPEN isNil {[at_device] call zrn_phone_fnc_openPhone}; uiSleep 0.3
#define SIM (zrn_phone_sims get at_number)
#define TEXTS ((SIM get "messages") apply {_x select 2})
#define RINGING (at_device in zrn_phone_incoming)
#define SOUND "z\zrn\addons\phone\data\sounds\ring_elise.wss"

// Result of a call to a number: text on the display
at_fnc_call = {
    params ["_number"];
    PRESS("end");
    TYPE(_number);
    PRESS("call");
    [{zrn_phone_state in ["result", "talking"]}, 10] WAIT;
    zrn_phone_result
};

// Sends a message like the phone does
at_fnc_write = {
    params ["_number", "_text"];
    ["zrn_phone_submitMessage", [player, at_device, _number, _text]] call CBA_fnc_serverEvent;
    uiSleep 1.5;
};

[
    ["One phone", {
        player allowDamage false;
        zrn_phone_deliveryTime = 0;
        closeDialog 0;
        {player removeItem _x} forEach PHONES;
        player setVariable ["zrn_phone_number", nil, true];
        {_y set ["holder", objNull]} forEach zrn_phone_sims;
        uiSleep 0.5;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        at_device = (keys zrn_phone_carried) param [0, ""];
        at_number = [player] call zrn_phone_fnc_getNumber;
        SIM set ["messages", []];
        SIM set ["log", []];
        zrn_phone_unread = createHashMap;
        OPEN;
        ["open", !isNull DISP] OK;
    }, 30],

    ["Limited uses", {
        at_log = [];
        ["registered", ["5550201", {at_log pushBack (_this select 2)}, {true}, [], 0, "", 1] call zrn_phone_fnc_registerNumber] OK;
        ["first call", ["5550201"] call at_fnc_call, LOC("Connected")] EQ;
        ["second call", ["5550201"] call at_fnc_call, LOC("Busy")] EQ;
        ["executed once", at_log, ["5550201"]] EQ;
        ["one more use", ["555 0201", 1, true] call zrn_phone_fnc_setNumberUses] OK;
        ["works again", ["5550201"] call at_fnc_call, LOC("Connected")] EQ;
        ["used up again", (zrn_phone_services get "5550201") get "uses", 0] EQ;
        ["5550201", -5, true] call zrn_phone_fnc_setNumberUses;
        ["not below 0", (zrn_phone_services get "5550201") get "uses", 0] EQ;
        ["5550201", -1] call zrn_phone_fnc_setNumberUses;
        ["5550201", 3, true] call zrn_phone_fnc_setNumberUses;
        ["unlimited stays unlimited", (zrn_phone_services get "5550201") get "uses", -1] EQ;
        ["unknown number", ["5559999", 1] call zrn_phone_fnc_setNumberUses, false] EQ;
        ["0 uses from the start", ["5550202", {}, {true}, [], 0, "", 0] call zrn_phone_fnc_registerNumber && {!([player, at_number, "5550202"] call zrn_phone_fnc_triggerNumber)}] OK;
    }, 60],

    ["Messages to a number: keyword, cooldown and answer", {
        at_log = [];
        ["5550203", {at_log pushBack [_this select 3, _this select 4]}, {(_this select 3) == "args"}, "args", 1, "Öffnen", -1, 3, "Verstanden"] call zrn_phone_fnc_registerNumber;
        ["5550203", "etwas anderes"] call at_fnc_write;
        ["wrong text", at_log, []] EQ;
        ["5550203", " öffnen "] call at_fnc_write;
        ["right text in lower case", at_log, [["args", " öffnen "]]] EQ;
        ["answer", [{"Verstanden" in TEXTS}, 5] WAIT] OK;
        ["from the number", ((SIM get "messages") select 0) select 1, "5550203"] EQ;
        ["5550203", "ÖFFNEN"] call at_fnc_write;
        ["cooldown", count at_log, 1] EQ;
        uiSleep 2;
        ["5550203", "ÖFFNEN"] call at_fnc_write;
        ["after the cooldown", count at_log, 2] EQ;
        ["calls are refused", ["5550203"] call at_fnc_call, LOC("Busy")] EQ;
        at_log = [];
        ["5550204", {at_log pushBack (_this select 4)}, {true}, [], 2] call zrn_phone_fnc_registerNumber;
        ["5550204", "hi"] call at_fnc_write;
        ["5550204"] call at_fnc_call;
        uiSleep 0.2;
        ["both", at_log, ["hi", ""]] EQ;
    }, 60],

    ["Condition without private variables", {
        at_log = [];
        // Uses the names of the function
        ["5550205", {at_log = _this}, {_number = 1; _unit = 2; _service = 3; _callerNumber = 4; true}, "x"] call zrn_phone_fnc_registerNumber;
        ["connected", ["5550205"] call at_fnc_call, LOC("Connected")] EQ;
        uiSleep 0.2;
        ["arguments", at_log, [player, at_number, "5550205", "x", ""]] EQ;
        ["5550206", {}, {}] call zrn_phone_fnc_registerNumber;
        ["nothing returned", ["5550206"] call at_fnc_call, LOC("Busy")] EQ;
    }, 40],

    ["Messages with a condition", {
        at_log = [];
        SIM set ["messages", []];
        ["refused", [player, "nein", "HQ", {at_log = _this; false}, "args"] call zrn_phone_fnc_sendMessage, 0] EQ;
        ["arguments", at_log, [player, at_number, "nein", "args"]] EQ;
        ["nothing returned", [player, "nil", "HQ", {}] call zrn_phone_fnc_sendMessage, 0] EQ;
        ["allowed", [[player, at_number], "ja", "555 0100", {true}] call zrn_phone_fnc_sendMessage, 1] EQ;
        ["arrived", [{TEXTS isEqualTo ["ja"]}, 5] WAIT, TEXTS] OK;
        ["sender without spaces", ((SIM get "messages") select 0) select 1, "5550100"] EQ;
    }],

    ["Contacts can be removed", {
        [player, "HQ", "555 0100"] call zrn_phone_fnc_addContact;
        ["added", (SIM get "contacts") findIf {(_x select 1) == "5550100"} != -1] OK;
        ["removed", [player, "555 0100"] call zrn_phone_fnc_removeContact, 1] EQ;
        ["gone", (SIM get "contacts") findIf {(_x select 1) == "5550100" && {!(_x select 2)}}, -1] EQ;
        ["nothing left to remove", [player, "555 0100"] call zrn_phone_fnc_removeContact, 0] EQ;
    }],

    ["Announcement", {
        at_ended = [];
        at_endedID = ["zrn_phone_conversationEnded", {at_ended = _this}] call CBA_fnc_addEventHandler;
        ["5550207", {}, {true}, [], 0, "", -1, 0, "", SOUND, "Sie rufen außerhalb der Zeiten an, bitte versuchen Sie es morgen noch einmal, vielen Dank und auf Wiederhören"] call zrn_phone_fnc_registerNumber;
        ["5550207"] call at_fnc_call;
        ["talking", zrn_phone_state, "talking"] EQ;
        private _soundID = zrn_phone_conversation param [3, -1];
        ["sound plays", [{(soundParams _this) isNotEqualTo []}, 1, _soundID] WAIT, _soundID] OK;
        ["text", TXT(20) != "" && {TXT(23) != ""}, TXT(20)] OK;
        private _first = TXT(20);
        PRESS("down");
        ["scrolls", TXT(20) != _first] OK;
        ["ends with the sound", [{at_ended isNotEqualTo []}, 10] WAIT] OK;
        ["completed", at_ended, [player, at_number, "5550207", "completed"]] EQ;
        ["display", [zrn_phone_state, zrn_phone_result], ["result", LOC("CallEnded")]] EQ;

        at_ended = [];
        ["5550207"] call at_fnc_call;
        _soundID = zrn_phone_conversation param [3, -1];
        PRESS("end");
        ["hung up", [{at_ended isNotEqualTo []}, 2] WAIT] OK;
        ["result", at_ended param [3, ""], "ended"] EQ;
        ["sound stopped", [{(soundParams _this) isEqualTo []}, 1, _soundID] WAIT] OK;
        ["nothing left", [zrn_phone_conversation, count zrn_phone_conversations], [[], 0]] EQ;
        PRESS("end");
    }, 60],

    ["Call of the mission is answered", {
        at_log = []; at_end = [];
        ["called", [player, "Boris", "sounds\call.wss", "", {at_log = _this}, "args", 1, 1, {at_end = _this}] call zrn_phone_fnc_callPhone, 1] EQ;
        ["rings", [{RINGING}, 3] WAIT] OK;
        ["display", [TXT(10), TXT(12), TXT(13), TXT(14)], [LOC("IncomingCall"), "Boris", LOC("Answer"), LOC("Decline")]] EQ;
        ["rings longer than one ringtone", !([{!RINGING}, 7] WAIT)] OK;
        PRESS("select");
        ["talking", [{zrn_phone_state == "talking"}, 3] WAIT] OK;
        ["header", TXT(10), "Boris"] EQ;
        ["code", [{at_log isNotEqualTo []}, 2] WAIT] OK;
        ["arguments", at_log, [player, at_number, "Boris", "args"]] EQ;
        ["ringing stopped", [RINGING, at_device in zrn_phone_ringing], [false, false]] EQ;
        ["file of the mission plays", [{(soundParams (zrn_phone_conversation param [3, -1])) isNotEqualTo []}, 1] WAIT] OK;

        // Put away and opened again
        closeDialog 0;
        uiSleep 0.5;
        ["continues when the phone is closed", zrn_phone_conversation isNotEqualTo []] OK;
        OPEN;
        ["shown again", zrn_phone_state, "talking"] EQ;
        ["ends", [{at_end isNotEqualTo []}, 10] WAIT] OK;
        ["end code", at_end, [player, at_number, "Boris", "args", "completed"]] EQ;
        ["in the call list as answered", ((SIM get "log") select 0) select [0, 2], ["Boris", 4]] EQ;
        ["not a missed call", (zrn_phone_unread getOrDefault [at_device, []]), []] EQ;
        ["no calls left", [count zrn_phone_missionCalls, count zrn_phone_calls], [0, 0]] EQ;
        PRESS("end");
    }, 60],

    ["Declined and missed calls are repeated", {
        at_end = []; at_log = [];
        [player, "Boris", "", "Hallo", {at_log = _this}, [], 2, 1, {at_end = _this}] call zrn_phone_fnc_callPhone;
        ["first attempt", [{RINGING}, 3] WAIT] OK;
        PRESS("end");
        ["stops", [{!RINGING}, 2] WAIT] OK;
        ["no result yet", at_end, []] EQ;
        ["second attempt", [{RINGING}, 5] WAIT] OK;
        // Nobody answers
        {_y set ["endTime", 0]} forEach zrn_phone_missionCalls;
        ["missed", [{at_end isNotEqualTo []}, 3] WAIT] OK;
        ["result", at_end param [4, ""], "missed"] EQ;
        ["not answered", at_log, []] EQ;
        ["missed call is shown", (zrn_phone_unread getOrDefault [at_device, []]), ["Boris"]] EQ;
        ["all gone", [count zrn_phone_missionCalls, count zrn_phone_calls], [0, 0]] EQ;
        zrn_phone_unread = createHashMap;

        // Until somebody answers
        at_end = [];
        [player, "Boris", "", "Hallo", {at_log = _this}, [], -1, 0, {at_end = _this}] call zrn_phone_fnc_callPhone;
        for "_i" from 1 to 3 do {
            ["rings " + str _i, [{RINGING}, 5] WAIT] OK;
            PRESS("clear");
            ["declined " + str _i, [{!RINGING}, 2] WAIT] OK;
        };
        ["rings again", [{RINGING}, 5] WAIT] OK;
        PRESS("call");
        ["text", [{TXT(20) == "Hallo"}, 3] WAIT] OK;
        uiSleep 2;
        ["stays without a sound", zrn_phone_state, "talking"] EQ;
        PRESS("clear");
        ["ended", [{(at_end param [4, ""]) == "ended"}, 3] WAIT] OK;
        PRESS("end");
    }, 90],

    ["Calls wait for the phone and can be cancelled", {
        [player, false] call zrn_phone_fnc_setPower;
        [player, "Boris", "", "Hallo"] call zrn_phone_fnc_callPhone;
        uiSleep 3;
        ["not while switched off", RINGING, false] EQ;
        [player, true] call zrn_phone_fnc_setPower;
        ["rings afterwards", [{RINGING}, 5] WAIT] OK;
        ["other caller", [player, "Ivan"] call zrn_phone_fnc_cancelCall, 0] EQ;
        ["cancelled", [player, "Boris"] call zrn_phone_fnc_cancelCall, 1] EQ;
        ["silent", [{!RINGING && {!(at_device in zrn_phone_ringing)}}, 2] WAIT] OK;
        ["nothing left", [count zrn_phone_missionCalls, count zrn_phone_calls], [0, 0]] EQ;
        zrn_phone_unread = createHashMap;

        // Answered in an application
        [player, "Boris", "", "Hallo"] call zrn_phone_fnc_callPhone;
        OPEN;
        ["rings", [{RINGING}, 5] WAIT] OK;
        ["ZRN_Snake"] call zrn_phone_fnc_openApp;
        call zrn_phone_fnc_updateDisplay;
        ["keys in an application", [TXT(13), TXT(14)], [LOC("Answer"), LOC("Decline")]] EQ;
        PRESS("select");
        ["talking", [{zrn_phone_state == "talking"}, 3] WAIT] OK;
        // Somebody else gets a busy signal and the phone doesn't ring
        ["busy for others", at_number in zrn_phone_conversations] OK;
        [player, false] call zrn_phone_fnc_setPower;
        ["switching off ends it", [{count zrn_phone_conversations == 0}, 4] WAIT] OK;
        [player, true] call zrn_phone_fnc_setPower;
        uiSleep 0.5;
        PRESS("end");
    }, 60],

    ["No reception", {
        OPEN;
        ["5550208", {}] call zrn_phone_fnc_registerNumber;
        ["changed", [player, 0] call zrn_phone_fnc_setReception, 1] EQ;
        ["can't call", ["5550208"] call at_fnc_call, LOC("NoNetwork")] EQ;
        ["not reachable", [at_number] call zrn_phone_fnc_isReachable, false] EQ;
        SIM set ["messages", []];
        ["5550208", "Hallo"] call at_fnc_write;
        ["can't write", TEXTS, []] EQ;
        [player, "spaeter", "HQ"] call zrn_phone_fnc_sendMessage;
        uiSleep 3;
        ["message waits", TEXTS, []] EQ;
        [player, 5] call zrn_phone_fnc_setReception;
        ["message arrives afterwards", [{TEXTS isEqualTo ["spaeter"]}, 5] WAIT] OK;
        ["can call again", ["5550208"] call at_fnc_call, LOC("Connected")] EQ;
        PRESS("end");
    }, 60],

    ["Areas without reception", {
        at_marker = createMarker ["at_area", [0, 0, 0]];
        ["unknown marker", ["at_nothing"] call zrn_phone_fnc_addReceptionArea, -1] EQ;
        private _far = ["at_area", 0] call zrn_phone_fnc_addReceptionArea;
        ["outside", SIM get "reception", 5] EQ;
        private _weak = [[getPosATL player, 50, 50], 2] call zrn_phone_fnc_addReceptionArea;
        ["weak", SIM get "reception", 2] EQ;
        private _jammer = "Land_PortableGenerator_01_F" createVehicle (player getRelPos [10, 0]);
        private _none = [[_jammer, 30, 30], 0, false, _jammer] call zrn_phone_fnc_addReceptionArea;
        ["lowest counts", SIM get "reception", 0] EQ;
        ["client knows", (zrn_phone_carried get at_device) select 6, 0] EQ;
        _jammer setPosATL [500, 500, 0];
        ["moves with the object", [{(SIM get "reception") == 2}, 5] WAIT] OK;
        _jammer setPosATL (player getRelPos [10, 0]);
        ["back again", [{(SIM get "reception") == 0}, 5] WAIT] OK;
        _jammer setDamage 1;
        ["destroyed", [{(SIM get "reception") == 2}, 5] WAIT] OK;
        ["area is gone", [_none] call zrn_phone_fnc_removeReceptionArea, false] EQ;
        ["removed", [_weak] call zrn_phone_fnc_removeReceptionArea] OK;
        ["full again", SIM get "reception", 5] EQ;
        [_far] call zrn_phone_fnc_removeReceptionArea;
        ["none left", count zrn_phone_receptionAreas, 0] EQ;
        deleteVehicle _jammer;
        deleteMarker "at_area";
    }, 60],

    ["Blocked explosives", {
        private _explosive = "IEDLandSmall_Remote_Ammo" createVehicle (player modelToWorld [0, 80, 0]);
        private _fnc_check = {[player, -1, _explosive, 0, _this] call ace_explosives_fnc_checkDetonateHandlers};
        ["allowed", "ACE_Cellphone" call _fnc_check, true] EQ;
        private _id = [[getPosATL _explosive, 20, 20]] call zrn_phone_fnc_addReceptionArea;
        ["area without the option", "ACE_Cellphone" call _fnc_check, true] EQ;
        [_id] call zrn_phone_fnc_removeReceptionArea;
        _id = [[getPosATL _explosive, 20, 20], 0, true] call zrn_phone_fnc_addReceptionArea;
        ["blocked", "ACE_Cellphone" call _fnc_check, false] EQ;
        ["not for other triggers", "ACE_Clacker" call _fnc_check, true] EQ;
        [_id] call zrn_phone_fnc_removeReceptionArea;
        ["allowed again", "ACE_Cellphone" call _fnc_check, true] EQ;
        deleteVehicle _explosive;
    }],

    ["Phone in an object", {
        closeDialog 0;
        private _object = "Land_Laptop_unfolded_F" createVehicle (player getRelPos [2, 0]);
        at_log = [];
        ["number", [_object, "5555 0301", {at_log = _this}, "args"] call zrn_phone_fnc_addPhoneObject, "55550301"] EQ;
        ["only one", [_object] call zrn_phone_fnc_addPhoneObject, ""] EQ;
        ["number is taken", ["Land_Laptop_unfolded_F" createVehicle [0, 0, 0], "55550301"] call zrn_phone_fnc_addPhoneObject, ""] EQ;
        [
            "55550301",
            [["Boris", "alt", 22.5], ["555 0100", "neu", 23, true]],
            [["5550100", 22], ["5550111", 23, true]],
            [["Boris", "555 0100"]]
        ] call zrn_phone_fnc_addContents;
        ["contents", ["55550301"] call zrn_phone_fnc_getContents, [
            [["5550100", "neu", 23, true], ["Boris", "alt", 22.5, false]],
            [["5550111", 23, true], ["5550100", 22, false]],
            [["Boris", "5550100"]]
        ]] EQ;
        ["action for players", _object getVariable ["zrn_phone_hasPhone", false]] OK;
        ["action was added", count (_object getVariable ["ace_interact_menu_actions", []]), 1] EQ;

        ["zrn_phone_takePhone", [player, _object]] call CBA_fnc_serverEvent;
        ["zrn_phone_takePhone", [player, _object]] call CBA_fnc_serverEvent; // Somebody else at the same time
        private _device = (zrn_phone_sims get "55550301") get "device";
        ["player has it", [{_this in zrn_phone_carried}, 10, _device] WAIT] OK;
        ["only once", {_x == _device} count (items player), 1] EQ;
        ["code", at_log select [0, 2], [player, "55550301"]] EQ;
        ["arguments", at_log param [3, ""], "args"] EQ;
        ["object is gone", [{isNull _this}, 2, _object] WAIT] OK;
        (zrn_phone_carried get _device) params ["_number", "_log", "_messages", "_contacts", "_isOwn"];
        ["on the phone", [_number, count _log, count _messages, _contacts, _isOwn], ["55550301", 2, 2, [["Boris", "5550100"]], false]] EQ;
        isNil {[_device] call zrn_phone_fnc_openPhone};
        uiSleep 0.3;
        ["no new messages", TXT(10), LOC("MyNumber")] EQ;
        closeDialog 0;
        player removeItem _device;
        ["removed", [{!(_this in zrn_phone_carried)}, 5, _device] WAIT] OK;
    }, 40],

    ["Entries written in a module", {
        private _nl = toString [13, 10];
        ["entries", ("22:30 | Boris | Um 5 | hinten" + _nl + _nl + "> 555 0100 | ok" + _nl + "Ivan|5550111") call zrn_phone_fnc_parseEntries, [
            [22.5, "Boris", false, "Um 5 | hinten"],
            [-1, "555 0100", true, "ok"],
            [-1, "Ivan", false, "5550111"]
        ]] EQ;
        ["empty", "" call zrn_phone_fnc_parseEntries, []] EQ;
        ["not a time", "25:00 | x" call zrn_phone_fnc_parseEntries, [[-1, "25:00", false, "x"]]] EQ;
    }],

    ["Sounds of a call", {
        OPEN;
        {
            _x params ["_name", "_sound", "_plays"];
            [player, "Boris", _sound, "Text"] call zrn_phone_fnc_callPhone;
            [{RINGING}, 5] WAIT;
            PRESS("select");
            [_name + ": talking", [{zrn_phone_state == "talking"}, 3] WAIT] OK;
            private _soundID = zrn_phone_conversation param [3, -1];
            [_name, [{(soundParams _this) isNotEqualTo []}, 1, _soundID] WAIT, _plays] EQ;
            uiSleep 1;
            [_name + ": text can still be read", zrn_phone_state, "talking"] EQ;
            PRESS("end"); PRESS("end");
            [{count zrn_phone_conversations == 0}, 3] WAIT;
        } forEach [
            ["class of CfgSounds", "at_sound", true],
            ["file of the mission", "sounds\call.wss", true],
            ["file of the mission with a backslash", "\sounds\call.wss", true],
            ["file of an addon", SOUND, true],
            ["missing file", "sounds\missing.ogg", false]
        ];
    }, 60],

    // Own test, so that it also runs if another one was aborted
    ["Clean up", {
        closeDialog 0;
        ["zrn_phone_conversationEnded", at_endedID] call CBA_fnc_removeEventHandler;
        {[_x] call zrn_phone_fnc_unregisterNumber} forEach ["5550201", "5550202", "5550203", "5550204", "5550205", "5550206", "5550207", "5550208"];
        zrn_phone_missionCalls = createHashMap;
        {[_x] call zrn_phone_fnc_removeReceptionArea} forEach (keys zrn_phone_receptionAreas);
        [at_number, 5] call zrn_phone_fnc_setReception;
        zrn_phone_unread = createHashMap;
        ["phone still works", [at_number] call zrn_phone_fnc_isReachable] OK;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
    }]
]
