// Calls between players need two clients, see mptest.VR (P24). Here: the config and what one machine does alone
// Needs no sound output: tools\autotest.ps1 default silent -Suite voice
#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define CLEAN {player removeItem _x} forEach PHONES; player setVariable ["zrn_phone_number", nil, true]; uiSleep 0.5
#define DEV(NUMBER) ((zrn_phone_sims get NUMBER) get "device")

[
    ["Setup", {
        player allowDamage false;
        zrn_phone_pingInterval = 0;
        CLEAN;
        player addItem "ZRN_Phone";
        ["ready", [{count zrn_phone_carried == 1}, 20] WAIT] OK;
        player addItem "ZRN_Phone";
        ["two phones", [{count zrn_phone_carried == 2}, 20] WAIT] OK;
        at_n1 = zrn_phone_personalNumbers get getPlayerUID player;
        at_n2 = ((keys zrn_phone_carried) apply {zrn_phone_deviceNumbers get _x}) select {_x != at_n1} select 0;
        at_links = [];
        at_serverLinks = [];
    }, 60],

    ["Voice system of the mission", {
        ["loaded", "at_silent" in zrn_phone_voiceOrder] OK;
        ["priority", (zrn_phone_voiceSystems get "at_silent") get "priority", 10] EQ;
        at_room = "A";
        at_voice = false;
        uiSleep 2.5;
        ["not without its condition", "at_silent" in zrn_phone_ownVoiceRooms, false] EQ;
        at_voice = true;
        ["room", [{(zrn_phone_ownVoiceRooms getOrDefault ["at_silent", ""]) == "A"}, 5] WAIT] OK;
        at_room = "";
        ["no room", [{!("at_silent" in zrn_phone_ownVoiceRooms)}, 5] WAIT] OK;
        at_room = "A";
        ["room again", [{"at_silent" in zrn_phone_ownVoiceRooms}, 5] WAIT] OK;
        ["server knows it", (values zrn_phone_voiceRooms) findIf {(_x getOrDefault ["at_silent", ""]) == "A"} != -1] OK;
        ["AI units can't talk", [player, at_other] call zrn_phone_fnc_getVoiceSystem, ""] EQ;
        ["not with yourself", [player, player] call zrn_phone_fnc_getVoiceSystem, ""] EQ;
    }, 40],

    ["Player has answered, the other one isn't a player", {
        isNil {at_connected = [at_other, at_n2, player, at_n1, "at_silent"] call zrn_phone_fnc_startVoiceCall};
        ["connected", at_connected] OK;
        // The caller rejects it at once
        ["no conversation is left", [{count zrn_phone_conversations == 0 && {count zrn_phone_voiceLinks == 0} && {zrn_phone_conversation isEqualTo []}}, 3] WAIT] OK;
        ["server starts and stops", at_serverLinks apply {_x select 0}, ["start", "stop"]] EQ;
        ["as often on the client", {(_x select 0) == "start"} count at_links, {(_x select 0) == "stop"} count at_links] EQ;
    }, 20],

    ["Conversation ends for both numbers", {
        at_links = [];
        at_serverLinks = [];
        private _link = createHashMapFromArray [["system", "at_silent"], ["linkID", "at_1"], ["units", [player, player]], ["numbers", [at_n1, at_n2]], ["qualities", [1, 1]]];
        isNil {
            zrn_phone_voiceLinks set [-5, _link];
            zrn_phone_conversations set [at_n1, [-5, player, at_n2, {}, []]];
            zrn_phone_conversations set [at_n2, [-5, player, at_n1, {}, []]];
            [player, DEV(at_n1), -5, at_n2, "", "", false, ["at_silent", "at_1", at_other, 1]] call zrn_phone_fnc_handleConversation;
        };
        ["started", at_links, [["start", "at_1", at_other, 1]]] EQ;
        // Two units that can't talk to each other
        ["ends by itself", [{count zrn_phone_conversations == 0 && {zrn_phone_conversation isEqualTo []}}, 3] WAIT] OK;
        ["stopped once", at_links select {(_x select 0) == "stop"}, [["stop", "at_1"]]] EQ;
        ["server stopped once", {(_x select 0) == "stop"} count at_serverLinks, 1] EQ;
    }, 20],

    ["Several callers", {
        private _device = DEV(at_n1);
        private _result = [];
        isNil {
            private _shown = {(zrn_phone_incoming getOrDefault [_device, ["none"]]) select 0};
            for "_i" from 1 to 6 do {
                zrn_phone_calls set [format ["at_%1", _i], [900000 + _i, format ["55%1", _i], at_n1, false, true, 1e9]];
            };
            [at_n1] call zrn_phone_fnc_ring;
            _result pushBack (call _shown);
            // Not the caller on the display
            [player, _device, true, "4711"] call zrn_phone_fnc_answerCall;
            _result pushBack count zrn_phone_calls;
            _result pushBack count zrn_phone_conversations;
            ["zrn_phone_stopRinging", [_device, zrn_phone_callCount]] call CBA_fnc_globalEvent;
            _result pushBack (call _shown);
            // During a conversation
            zrn_phone_conversations set [at_n1, [-6, player, "4711", {}, []]];
            [at_n1] call zrn_phone_fnc_ring;
            _result pushBack (call _shown);
            [player, _device, true, "551"] call zrn_phone_fnc_answerCall;
            _result pushBack count zrn_phone_calls;
            zrn_phone_conversations deleteAt at_n1;
        };
        ["oldest is shown, others aren't answered, quiet during a conversation", _result, ["551", 6, 0, "none", "none", 6]] EQ;
        // None of the callers exists
        ["calls of callers who have left end", [{count zrn_phone_calls == 0 && {!(_this in zrn_phone_incoming)}}, 5, _device] WAIT] OK;
    }, 20],

    ["No free line", {
        at_noLine = true;
        private _connected = [at_other, at_n2, player, at_n1, "at_silent"] call zrn_phone_fnc_startVoiceCall;
        ["not connected", _connected, false] EQ;
        ["nothing is left", count zrn_phone_voiceLinks + count zrn_phone_conversations, 0] EQ;
        at_noLine = false;
        at_voice = false;
        CLEAN;
    }, 20]
]
