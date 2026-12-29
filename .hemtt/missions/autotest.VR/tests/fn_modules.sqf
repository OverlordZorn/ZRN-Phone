#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define SIM (zrn_phone_sims get at_number)
#define TEXTS ((SIM get "messages") apply {_x select 2})

// Creates a module without the framework of the game and sets its attributes
at_fnc_module = {
    params ["_type", "_attributes", ["_objects", []]];

    private _logic = (createGroup sideLogic) createUnit ["zrn_phone_" + _type, getPosATL player, [], 0, "CAN_COLLIDE"];
    {_logic setVariable _x} forEach _attributes;
    _logic synchronizeObjectsAdd _objects;
    at_modules pushBack _logic;

    _logic
};

[
    ["Classes and attributes", {
        player allowDamage false;
        zrn_phone_deliveryTime = 0;
        at_modules = [];
        closeDialog 0;
        {player removeItem _x} forEach PHONES;
        {_y set ["holder", objNull]} forEach zrn_phone_sims;
        uiSleep 0.5;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 15] WAIT] OK;
        at_device = (keys zrn_phone_carried) param [0, ""];
        at_number = [player] call zrn_phone_fnc_getNumber;
        {
            _x params ["_type", "_names"];
            private _config = configFile >> "CfgVehicles" >> "zrn_phone_" + _type;
            [_type + " in the editor", getNumber (_config >> "scope"), 2] EQ;
            [_type + " not in Zeus", getNumber (_config >> "scopeCurator") < 2] OK;
            [_type + " function", !isNil (getText (_config >> "function")), getText (_config >> "function")] OK;
            [_type + " name", getText (_config >> "displayName") != "" && {!("STR_" in getText (_config >> "displayName"))}, getText (_config >> "displayName")] OK;

            {
                private _attribute = _config >> "Attributes" >> _x;
                private _control = getText (_attribute >> "control");
                [
                    _type + " " + _x,
                    isClass _attribute && {isClass (configFile >> "Cfg3DEN" >> "Attributes" >> _control)} && {getText (_attribute >> "expression") != ""} && {getText (_attribute >> "property") != ""},
                    [_control, getText (_attribute >> "expression")]
                ] OK;
            } forEach _names;
        } forEach [
            ["moduleNumber", ["number", "trigger", "keyword", "code", "condition", "uses", "cooldown", "reply", "sound", "text", "contactName", "contactRecipients"]],
            ["moduleMessage", ["recipients", "numbers", "sender", "text", "condition", "delay"]],
            ["moduleContact", ["contactName", "number", "contactRecipients"]],
            ["moduleCall", ["recipients", "numbers", "caller", "sound", "text", "attempts", "pause", "code", "endCode", "condition", "delay"]],
            ["moduleObject", ["number", "messages", "calls", "contacts", "code", "deleteObject"]],
            ["moduleReception", ["reception", "blocksExplosives"]]
        ];
        ["Zeus module", getText (configFile >> "CfgVehicles" >> "zrn_phone_moduleZeusMessage" >> "curatorInfoType"), "zrn_phone_RscZeusMessage"] EQ;
        ["Zeus window", isClass (configFile >> "zrn_phone_RscZeusMessage")] OK;
    }, 40],

    ["Phone Number", {
        at_log = [];
        private _logic = ["moduleNumber", [
            ["number", "555 0401"], ["trigger", 0], ["code", "at_log = _this"], ["condition", "(_this select 3) getVariable ['at_open', true]"],
            ["uses", 2], ["contactName", "Tor"], ["contactRecipients", 1]
        ]] call at_fnc_module;
        [_logic, [], true] call zrn_phone_fnc_moduleNumber;
        ["registered", "5550401" in zrn_phone_services] OK;
        ["contact for all players", [{(SIM get "contacts") findIf {(_x select 0) == "Tor"} != -1}, 3] WAIT] OK;
        ["used", [player, at_number, "5550401"] call zrn_phone_fnc_triggerNumber] OK;
        uiSleep 0.2;
        ["module instead of arguments", at_log, [player, at_number, "5550401", _logic, ""]] EQ;
        ["counter for triggers", _logic getVariable ["zrn_phone_useCount", 0], 1] EQ;
        _logic setVariable ["at_open", false];
        ["condition", [player, at_number, "5550401"] call zrn_phone_fnc_triggerNumber, false] EQ;
        [_logic, [], false] call zrn_phone_fnc_moduleNumber;
        ["gone with the trigger", "5550401" in zrn_phone_services, false] EQ;
        [_logic, [], true] call zrn_phone_fnc_moduleNumber;
        ["remaining uses are kept", (zrn_phone_services get "5550401") get "uses", 1] EQ;

        // Another registration is not removed by the module
        ["5550401", {}] call zrn_phone_fnc_registerNumber;
        [_logic, [], false] call zrn_phone_fnc_moduleNumber;
        ["registration of a script stays", "5550401" in zrn_phone_services] OK;
        ["5550401"] call zrn_phone_fnc_unregisterNumber;
        [player, "5550401"] call zrn_phone_fnc_removeContact;
    }],

    ["Phone Message", {
        SIM set ["messages", []];
        private _logic = ["moduleMessage", [["recipients", 6], ["sender", "HQ"], ["text", "sync"], ["condition", "(_this select 0) == player"]], [player]] call at_fnc_module;
        [_logic, [], true] call zrn_phone_fnc_moduleMessage;
        ["synchronized unit", [{TEXTS isEqualTo ["sync"]}, 4] WAIT, TEXTS] OK;
        [_logic, [], false] call zrn_phone_fnc_moduleMessage;
        uiSleep 1;
        ["nothing when deactivated", count TEXTS, 1] EQ;
        [_logic, [], true] call zrn_phone_fnc_moduleMessage;
        ["every activation", [{count TEXTS == 2}, 4] WAIT] OK;

        SIM set ["messages", []];
        {
            _x params ["_recipients", "_text"];
            [["moduleMessage", [["recipients", _recipients], ["numbers", at_number + ", 555 0100"], ["text", _text], ["condition", ""]]] call at_fnc_module, [], true] call zrn_phone_fnc_moduleMessage;
        } forEach [[1, "all"], [2, "west"], [3, "east"], [7, "numbers"]];
        uiSleep 2;
        private _texts = TEXTS;
        _texts sort true;
        ["all, own side and number, but not the other side", _texts, ["all", "numbers", "west"]] EQ;

        SIM set ["messages", []];
        [["moduleMessage", [["recipients", 1], ["text", "delay"], ["delay", 2]]] call at_fnc_module, [], true] call zrn_phone_fnc_moduleMessage;
        uiSleep 1;
        ["not yet", TEXTS, []] EQ;
        ["after the delay", [{TEXTS isEqualTo ["delay"]}, 4] WAIT] OK;
    }, 60],

    ["Waits for a phone that isn't ready", {
        player removeItem at_device;
        ["gone", [{!(at_device in zrn_phone_carried)}, 5] WAIT] OK;
        SIM set ["messages", []];
        [["moduleMessage", [["recipients", 1], ["text", "later"]]] call at_fnc_module, [], true] call zrn_phone_fnc_moduleMessage;
        uiSleep 1;
        ["nothing yet", TEXTS, []] EQ;
        player addItem "ZRN_Phone";
        ["phone", [{at_device in zrn_phone_carried}, 10] WAIT] OK;
        ["message", [{TEXTS isEqualTo ["later"]}, 5] WAIT, TEXTS] OK;
    }, 40],

    ["Phone Contact", {
        private _object = "Land_Laptop_unfolded_F" createVehicle (player getRelPos [2, 0]);
        private _logic = ["moduleContact", [["contactName", "Informant"], ["number", "555 0402"], ["contactRecipients", 0]], [_object, player]] call at_fnc_module;
        ["synchronized objects", (_logic call zrn_phone_fnc_getSyncedObjects), [_object]] EQ;
        [_logic, [], true] call zrn_phone_fnc_moduleContact;
        uiSleep 0.5;
        ["nobody gets it", (SIM get "contacts") findIf {(_x select 0) == "Informant"}, -1] EQ;
        private _actions = _object getVariable ["ace_interact_menu_actions", []];
        ["interaction", count _actions, 1] EQ;
        private _action = (_actions param [0, [[]]]) select 0;
        ["name", _action param [1, ""], format [localize "STR_ZRN_Phone_SaveNumberOf", "Informant"]] EQ;
        ["possible", [_object, player, _action select 6] call (_action select 4)] OK;
        [_object, player, _action select 6] call (_action select 3);
        ["saved", [{((zrn_phone_carried get at_device) select 3) findIf {_x isEqualTo ["Informant", "5550402"]} != -1}, 3] WAIT] OK;
        ["not in the profile", zrn_phone_contacts findIf {(_x select 1) == "5550402"}, -1] EQ;
        ["only once", [_object, player, _action select 6] call (_action select 4), false] EQ;
        [player, "5550402"] call zrn_phone_fnc_removeContact;
        deleteVehicle _object;
    }],

    ["Phone Call", {
        at_log = []; at_end = [];
        private _logic = ["moduleCall", [["recipients", 1], ["caller", "Boris"], ["text", "Hallo"], ["attempts", 1], ["code", "at_log = _this"], ["endCode", "at_end = _this"], ["condition", "true"]]] call at_fnc_module;
        [_logic, [], true] call zrn_phone_fnc_moduleCall;
        ["rings", [{at_device in zrn_phone_incoming}, 5] WAIT] OK;
        ["zrn_phone_answerCall", [player, at_device, true]] call CBA_fnc_serverEvent;
        ["code", [{at_log isNotEqualTo []}, 3] WAIT] OK;
        ["arguments", at_log, [player, at_number, "Boris", _logic]] EQ;
        ["counter", _logic getVariable ["zrn_phone_useCount", 0], 1] EQ;
        [false] call zrn_phone_fnc_hangUp;
        ["end code", [{at_end isNotEqualTo []}, 3] WAIT] OK;
        ["result", at_end, [player, at_number, "Boris", _logic, "ended"]] EQ;
        [["moduleCall", [["recipients", 1], ["condition", "false"]]] call at_fnc_module, [], true] call zrn_phone_fnc_moduleCall;
        uiSleep 1;
        ["condition", count zrn_phone_missionCalls, 0] EQ;
    }, 40],

    ["Phone Object", {
        private _objects = [2, 3] apply {"Land_Laptop_unfolded_F" createVehicle (player getRelPos [_x, 90])};
        at_log = [];
        private _logic = ["moduleObject", [["number", "55550403"], ["messages", "22:30 | Boris | Um 5"], ["calls", "> 5550100"], ["contacts", "Boris | 5550100"], ["code", "at_log = _this"], ["deleteObject", false]], _objects] call at_fnc_module;
        [_logic, [], true] call zrn_phone_fnc_moduleObject;
        [_logic, [], true] call zrn_phone_fnc_moduleObject;
        private _with = _objects select {_x getVariable ["zrn_phone_hasPhone", false]};
        ["in one of them", count _with, 1] EQ;
        (["55550403"] call zrn_phone_fnc_getContents) params [["_messages", []], ["_calls", []], ["_contacts", []]];
        ["contents", [_messages, _calls apply {[_x select 0, _x select 2]}, _contacts], [[["Boris", "Um 5", 22.5, false]], [["5550100", true]], [["Boris", "5550100"]]]] EQ;
        ["zrn_phone_takePhone", [player, _with param [0, objNull]]] call CBA_fnc_serverEvent;
        ["found", [{_this getVariable ["zrn_phone_isFound", false]}, 5, _logic] WAIT] OK;
        ["arguments", at_log, [player, "55550403", _with param [0, objNull], _logic]] EQ;
        ["object stays", !isNull (_with param [0, objNull])] OK;
        private _device = (zrn_phone_sims get "55550403") get "device";
        ["player has it", [{_this in zrn_phone_carried}, 10, _device] WAIT] OK;
        player removeItem _device;
        {deleteVehicle _x} forEach _objects;
        uiSleep 0.5;
    }, 40],

    ["Phone Reception", {
        private _logic = ["moduleReception", [["reception", 1], ["blocksExplosives", true], ["objectArea", [100, 100, 0, false, -1]]]] call at_fnc_module;
        [_logic, [], true] call zrn_phone_fnc_moduleReception;
        ["area around the module", SIM get "reception", 1] EQ;
        [_logic, [], true] call zrn_phone_fnc_moduleReception;
        ["only one area", count zrn_phone_receptionAreas, 1] EQ;
        [_logic, [], false] call zrn_phone_fnc_moduleReception;
        ["gone with the trigger", [SIM get "reception", count zrn_phone_receptionAreas, zrn_phone_blockedAreas], [5, 0, []]] EQ;

        private _jammer = "Land_PortableGenerator_01_F" createVehicle (player getRelPos [10, 0]);
        _logic synchronizeObjectsAdd [_jammer];
        [_logic, [], true] call zrn_phone_fnc_moduleReception;
        ["jammer", SIM get "reception", 1] EQ;
        _jammer setDamage 1;
        ["destroyed", [{(SIM get "reception") == 5}, 5] WAIT] OK;
        [_logic, [], false] call zrn_phone_fnc_moduleReception;
        deleteVehicle _jammer;
    }],

    ["Activated by the game with a trigger", {
        at_triggerActive = false;
        private _trigger = createTrigger ["EmptyDetector", getPosATL player, false];
        _trigger setTriggerActivation ["NONE", "PRESENT", true];
        _trigger setTriggerStatements ["at_triggerActive", "", ""];
        _trigger setTriggerInterval 0.1;
        // Everything in one frame, so that the trigger is synchronized before the module starts
        isNil {
            at_logic = (createGroup sideLogic) createUnit ["zrn_phone_moduleNumber", getPosATL player, [], 0, "CAN_COLLIDE"];
            at_logic setVariable ["number", "5550404"];
            at_logic setVariable ["code", "at_log = _this"];
            _trigger synchronizeObjectsAdd [at_logic];
            at_logic setVariable ["BIS_fnc_initModules_disableAutoActivation", false, true];
        };
        at_modules pushBack at_logic;
        uiSleep 3;
        ["waits for the trigger", "5550404" in zrn_phone_services, false] EQ;
        at_triggerActive = true;
        ["registered", [{"5550404" in zrn_phone_services}, 10] WAIT] OK;
        at_triggerActive = false;
        ["removed again", [{!("5550404" in zrn_phone_services)}, 10] WAIT] OK;
        at_triggerActive = true;
        ["repeatable", [{"5550404" in zrn_phone_services}, 10] WAIT] OK;
        deleteVehicle _trigger;
        ["5550404"] call zrn_phone_fnc_unregisterNumber;
    }, 60],

    ["Message from Zeus", {
        SIM set ["messages", []];
        at_count = -1;
        private _id = ["zrn_phone_messagesSent", {at_count = _this select 0}] call CBA_fnc_addEventHandler;
        [[player], "Zeus", "HQ"] call zrn_phone_fnc_moduleZeusMessage;
        ["message", [{TEXTS isEqualTo ["Zeus"]}, 4] WAIT, TEXTS] OK;
        ["feedback", at_count, 1] EQ;
        [[at_other], "Zeus", "HQ"] call zrn_phone_fnc_moduleZeusMessage;
        uiSleep 0.5;
        ["unit without a phone", at_count, count ((items at_other) select {_x in zrn_phone_deviceNumbers}) min 1] EQ;
        ["zrn_phone_messagesSent", _id] call CBA_fnc_removeEventHandler;
    }],

    // Own test, so that it also runs if another one was aborted
    ["Clean up", {
        {deleteVehicle _x} forEach at_modules;
        zrn_phone_phoneTasks = [];
        zrn_phone_missionCalls = createHashMap;
        {[_x] call zrn_phone_fnc_removeReceptionArea} forEach (keys zrn_phone_receptionAreas);
        ["phone still works", [at_number] call zrn_phone_fnc_isReachable] OK;
        {player removeItem _x} forEach PHONES;
        uiSleep 0.5;
    }]
]
