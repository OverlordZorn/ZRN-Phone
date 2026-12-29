#define EQ call autotest_fnc_checkEqual
#define OK call autotest_fnc_check
#define WAIT call autotest_fnc_waitFor
#define DISP (uiNamespace getVariable ["zrn_phone_display", displayNull])
#define TXT(IDC) (ctrlText (DISP displayCtrl IDC))
#define PRESS(KEY) [KEY] call zrn_phone_fnc_pressKey; [KEY] call zrn_phone_fnc_holdKey; [] call zrn_phone_fnc_releaseKey
#define TYPE(NUM) {PRESS(_x)} forEach (NUM splitString "")
#define PHONES ((items player) select {"ZRN_Phone" in _x})
#define CLEAN {player removeItem _x} forEach PHONES; player setVariable ["zrn_phone_number", nil, true]; uiSleep 0.5
#define SHOT(NAME) diag_log text format ["[SHOT] %1", NAME]; uiSleep 2.5

#define TEXT (toString zrn_phone_text)
#define RELEASE zrn_phone_holdID = zrn_phone_holdID + 1
#define MESSAGES(DEVICE) ((zrn_phone_sims get (zrn_phone_deviceNumbers get DEVICE)) get "messages")
#define PENDING(NUM) ((zrn_phone_pending getOrDefault [NUM, [0, []]]) select 1)
#define OPEN(DEVICE) isNil {[DEVICE] call zrn_phone_fnc_openPhone}
#define ROWS ([30, 31, 32] apply {TXT(_x)})
#define INVERTED ([30, 31, 32] select {((ctrlBackgroundColor (DISP displayCtrl _x)) select 3) > 0.5})
#define ROW (ctrlText (DISP displayCtrl (INVERTED param [0, -1])))
#define DETAIL TXT(15)
#define LINES ([20, 21, 22, 23] apply {TXT(_x)})

[
    ["Two phones without contacts", {
        player allowDamage false;
        zrn_phone_deliveryTime = 0;
        // Real keys and clicks would disturb the tests, they are only logged
        if (isNil "at_guard") then {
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
        CLEAN;
        at_contacts = +zrn_phone_contacts;
        zrn_phone_contacts = [];
        zrn_phone_unread = createHashMap;
        {_y set ["holder", objNull]} forEach zrn_phone_sims; // Otherwise a phone of the first suite could come back
        {_y set ["contacts", []]} forEach zrn_phone_sims; // Contacts of the real profile would stay on the phone
        zrn_phone_draft = ["", []];
        zrn_phone_textMode = (zrn_phone_textModes findIf {(_x select 0) == "abc"});
        player addItem "ZRN_Phone"; player addItem "ZRN_Phone";
        ["both ready", [{count zrn_phone_carried == 2}, 15] WAIT] OK;
        at_p1 = ((((zrn_phone_sims getOrDefault [zrn_phone_personalNumbers getOrDefault [getPlayerUID player, ""], createHashMap]) getOrDefault ["device", ""])));
        at_p2 = (PHONES - [at_p1]) param [0, ""];
        at_n1 = zrn_phone_deviceNumbers get at_p1;
        at_n2 = zrn_phone_deviceNumbers get at_p2;
        // Messages of the first suite
        zrn_phone_pending = createHashMap;
        {(zrn_phone_sims get _x) set ["messages", []]} forEach [at_n1, at_n2];
        {(zrn_phone_carried get _x) set [2, []]} forEach [at_p1, at_p2];
        ["own phone", (zrn_phone_carried get at_p1) select 4, true] EQ;
        ["other phone", (zrn_phone_carried get at_p2) select 4, false] EQ;
        uiSleep 0.5;
        ["no contacts", (zrn_phone_carried get at_p1) select 3, []] EQ;
    }, 30],

    ["Lines of a text", {
        private _fnc_wrap = {params ["_t", "_c"]; [toArray _t, _c] call zrn_phone_fnc_wrapText};
        ["words", ["Return to base", 10] call _fnc_wrap, ["Return to", "base"]] EQ;
        ["long word", ["abcdefghijkl", 5] call _fnc_wrap, ["abcde", "fghij", "kl"]] EQ;
        ["exact line", ["ab cd", 2] call _fnc_wrap, ["ab", "cd"]] EQ;
        ["line break", ["a" + toString [13, 10] + "b", 5] call _fnc_wrap, ["a", "b"]] EQ;
        ["empty", ["", 5] call _fnc_wrap, [""]] EQ;
        ["number", "12345678" call zrn_phone_fnc_formatNumber, "1234 5678"] EQ;
        ["name with 8 characters", "Overlord" call zrn_phone_fnc_formatNumber, "Overlord"] EQ;
        ["umlauts count once", ["äöü ÄÖÜ", 3] call _fnc_wrap, ["äöü", "ÄÖÜ"]] EQ;
    }],

    ["Writing with the keys of the phone", {
        OPEN(at_p1);
        ["open", [{!isNull DISP}, 5] WAIT] OK;
        PRESS("select"); PRESS("down"); PRESS("select"); PRESS("select");
        ["writing", zrn_phone_state, "text"] EQ;
        TYPE("442555");
        uiSleep 1.2;
        TYPE("5556660"); TYPE("22222");
        ["text", TEXT, "hallo ä"] EQ;
        ["umlaut counts once", count zrn_phone_text, 7] EQ;
        ["header", TXT(10), "abc " + str (zrn_phone_messageLength - 7)] EQ;
        ["no cursor while the key can change", TXT(20), "hallo ä"] EQ;
        uiSleep 1.2;
        ["cursor", TXT(20), "hallo ä_"] EQ;
        PRESS("#"); PRESS("2");
        ["upper case", TEXT, "hallo äA"] EQ;
        uiSleep 1.2;
        TYPE("22222");
        ["upper case umlaut", TEXT, "hallo äAÄ"] EQ;
        PRESS("#"); TYPE("55");
        ["digits", TEXT, "hallo äAÄ55"] EQ;
        PRESS("#");
        PRESS("clear"); PRESS("clear"); PRESS("clear"); PRESS("clear");
        ["deleted", TEXT, "hallo ä"] EQ;
        ["back at the first mode", (zrn_phone_textModes select zrn_phone_textMode) select 0, "abc"] EQ;
        TYPE("1111");
        ["punctuation", TEXT, "hallo ä!"] EQ;
        uiSleep 1.2;
        SHOT("text");
        PRESS("7"); ["7"] call zrn_phone_fnc_holdKey;
        uiSleep 0.8;
        ["held key", TEXT, "hallo ä!7"] EQ;
        PRESS("clear");
        PRESS("7"); ["7"] call zrn_phone_fnc_holdKey; RELEASE;
        uiSleep 0.8;
        ["released key", TEXT, "hallo ä!p"] EQ;
        PRESS("clear");
        PRESS("7"); PRESS("up"); ["up"] call zrn_phone_fnc_holdKey;
        uiSleep 0.8;
        ["held arrow", TEXT, "hallo ä!p"] EQ;
        PRESS("clear");
    }, 40],

    ["Limit and draft", {
        private _old = +zrn_phone_text;
        while {count zrn_phone_text < zrn_phone_messageLength} do {zrn_phone_text pushBack 97};
        PRESS("2"); PRESS("2");
        ["not longer than allowed", count zrn_phone_text, zrn_phone_messageLength] EQ;
        ["last character unchanged", zrn_phone_text select -1, 97] EQ;
        ["header", TXT(10), "abc 0"] EQ;
        zrn_phone_text resize count _old;
        closeDialog 0;
        uiSleep 0.3;
        OPEN(at_p1);
        PRESS("select"); PRESS("down"); PRESS("select"); PRESS("select");
        ["draft is still there", TEXT, "hallo ä!"] EQ;
        PRESS("end");
        [at_n2] call zrn_phone_fnc_writeMessage;
        PRESS("clear");
        [""] call zrn_phone_fnc_writeMessage;
        ["draft survives opening another text", TEXT, "hallo ä!"] EQ;
    }],

    ["Keyboard", {
        private _direct = zrn_phone_directInput;
        private _numpad = zrn_phone_numpadLayout;
        zrn_phone_directInput = false;
        [DISP, 120] call zrn_phone_fnc_onChar;
        ["no direct input by default", TEXT, "hallo ä!"] EQ;
        zrn_phone_directInput = true;
        {[DISP, _x] call zrn_phone_fnc_onChar} forEach [8, 13, 120, 228, 1078];
        ["direct input", zrn_phone_text select [8], [120, 228, 1078]] EQ;
        ["digit is left to the character event", [DISP, 3] call zrn_phone_fnc_onKeyDown, false] EQ;
        ["backspace", [DISP, 14] call zrn_phone_fnc_onKeyDown, true] EQ;
        zrn_phone_keysDown = [];
        PRESS("clear"); PRESS("clear");
        zrn_phone_directInput = false;
        zrn_phone_numpadLayout = 0;
        [DISP, 71] call zrn_phone_fnc_onKeyDown; zrn_phone_keysDown = []; RELEASE;
        ["numpad 7 by digit", TEXT, "hallo ä!p"] EQ;
        PRESS("clear");
        zrn_phone_numpadLayout = 1;
        [DISP, 71] call zrn_phone_fnc_onKeyDown; zrn_phone_keysDown = []; RELEASE;
        ["numpad 7 by position", TEXT, "hallo ä!."] EQ;
        PRESS("clear");
        zrn_phone_directInput = _direct;
        zrn_phone_numpadLayout = _numpad;

        // Holding backspace stops at the empty text
        private _text = +zrn_phone_text;
        for "_i" from 1 to 30 do {[DISP, 14] call zrn_phone_fnc_onKeyDown};
        ["empty but still writing", [zrn_phone_state, zrn_phone_text], ["text", []]] EQ;
        zrn_phone_keysDown = [];
        zrn_phone_text append _text;
    }],

    ["Sending to an unknown number", {
        PRESS("select");
        ["asks for the number", zrn_phone_state, "number"] EQ;
        SHOT("number");
        TYPE("999");
        PRESS("select");
        ["sending", zrn_phone_state, "sending"] EQ;
        ["result", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["unknown", zrn_phone_result, localize "STR_ZRN_Phone_Unavailable"] EQ;
        ["not saved as sent", MESSAGES(at_p1), []] EQ;
        ["text is kept", toString (zrn_phone_draft select 1), "hallo ä!"] EQ;
    }],

    ["Sending to the other phone", {
        at_events = [];
        at_eh = ["zrn_phone_messaged", {at_events pushBack _this}] call CBA_fnc_addEventHandler;
        PRESS("select"); PRESS("down"); PRESS("select"); PRESS("select"); PRESS("select");
        TYPE(at_n2);
        PRESS("select");
        ["result", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["sent", zrn_phone_result, localize "STR_ZRN_Phone_MessageSent"] EQ;
        SHOT("sent");
        // Late result of another message
        zrn_phone_state = "sending";
        [player, zrn_phone_device, false, "4711"] call zrn_phone_fnc_handleMessageResult;
        ["other number is ignored", zrn_phone_state, "sending"] EQ;
        zrn_phone_state = "result";
        ["draft is gone", zrn_phone_draft select 1, []] EQ;
        ["API event", at_events, [[player, at_n1, at_n2, "hallo ä!"]]] EQ;
        ["zrn_phone_messaged", at_eh] call CBA_fnc_removeEventHandler;
        ["saved as sent", (MESSAGES(at_p1) param [0, []]) select [1, 2], [at_n2, "hallo ä!"]] EQ;
        ["delivered", [(MESSAGES(at_p1) param [0, [0, 0, 0, 0, -1]]) select 4, (((zrn_phone_carried get at_p1) select 2) param [0, [0, 0, 0, 0, -1]]) select 4], [3, 3]] EQ;
        ["arrived", (MESSAGES(at_p2) param [0, []]) select [1, 2], [at_n1, "hallo ä!"]] EQ;
        ["unread", (((zrn_phone_carried get at_p2) select 2) param [0, [0, 0, 0, 0, -1]]) select 4, 2] EQ;
    }],

    ["Reading and answering", {
        OPEN(at_p2);
        uiSleep 0.3;
        ["start screen", [TXT(10), TXT(12)], [format ["%1: 1", localize "STR_ZRN_Phone_Messages"], "  " + (at_n1 call zrn_phone_fnc_formatNumber)]] EQ;
        private _fnc_inside = {
            // The envelope is on the display, left of the name and doesn't cover it
            private _line = DISP displayCtrl 12;
            private _icon = ctrlPosition (DISP displayCtrl 38);
            (ctrlPosition _line) params ["_x0", "_y0", "_w0", "_h0"];
            private _full = ctrlTextWidth _line;
            private _name = (trim ctrlText _line) getTextWidth ["EtelkaMonospacePro", ctrlFontHeight _line];
            private _nameX = _x0 + (_w0 + _full) / 2 - 0.008 - _name;
            [format ["envelope %1, line %2, width %3, name from %4", _icon, [_x0, _y0, _w0, _h0], _full, _nameX]] call autotest_fnc_log;
            ctrlShown (DISP displayCtrl 38) && {"unread_ca" in ctrlText (DISP displayCtrl 38)} && {(_icon select 0) >= _x0} && {(_icon select 0) + (_icon select 2) <= _nameX} &&
            {(_icon select 1) >= _y0} && {(_icon select 1) + (_icon select 3) <= _y0 + _h0}
        };
        ["envelope on the start screen", call _fnc_inside] OK;
        SHOT("newmessage");
        private _oldMessages = +((zrn_phone_carried get at_p2) select 2);
        (((zrn_phone_carried get at_p2) select 2) select 0) set [1, "Hauptquartier Nordwest 12"];
        call zrn_phone_fnc_updateDisplay;
        ["also with a long name", call _fnc_inside] OK;
        SHOT("newlong");
        (((zrn_phone_carried get at_p2) select 2) select 0) set [1, "HQ"];
        call zrn_phone_fnc_updateDisplay;
        ["also with a short name", call _fnc_inside] OK;
        SHOT("newshort");
        (zrn_phone_carried get at_p2) set [2, _oldMessages];
        call zrn_phone_fnc_updateDisplay;
        PRESS("select"); PRESS("down"); PRESS("select");
        ["not in the list", ctrlShown (DISP displayCtrl 38), false] EQ;
        ["first entry", (zrn_phone_entries select 0) select 0, localize "STR_ZRN_Phone_WriteMessage"] EQ;
        ["starts with the unread one", zrn_phone_index, 1] EQ;
        ["list", [zrn_phone_list, ROW, DETAIL], ["messages", "  " + (at_n1 call zrn_phone_fnc_formatNumber), "hallo ä!"]] EQ;
        private _fnc_envelopes = {[35, 36, 37] select {ctrlShown (DISP displayCtrl _x)}};
        ["envelope only at the unread one", call _fnc_envelopes, [36]] EQ;
        ["file of the envelope", fileExists "\z\zrn\addons\phone\ui\unread_ca.paa"] OK;
        SHOT("messages");
        PRESS("select");
        ["text", (LINES) select [0, 3], ["hallo ä!", "", [((MESSAGES(at_p2)) select 0) select 3, "HH:MM"] call BIS_fnc_timeToString]] EQ;
        ["read on the client", (((zrn_phone_carried get at_p2) select 2) select 0) select 4, 1] EQ;
        ["read on the server", ((MESSAGES(at_p2)) select 0) select 4, 1] EQ;
        SHOT("read");
        ["no envelope while reading", call _fnc_envelopes, []] EQ;
        PRESS("clear");
        ["read ones have none", [call _fnc_envelopes, ROW], [[], at_n1 call zrn_phone_fnc_formatNumber]] EQ;
        PRESS("select");
        PRESS("select");
        ["options", zrn_phone_entries apply {_x select 1}, ["write", "call", "save", "delete"]] EQ;
        SHOT("options");
        PRESS("select");
        ["answer", [zrn_phone_state, zrn_phone_recipient], ["text", at_n1]] EQ;
        TYPE("666"); TYPE("55");
        PRESS("select");
        ["sent without asking for the number", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["arrived", (MESSAGES(at_p1) select 0) select [1, 2], [at_n2, "ok"]] EQ;
    }, 40],

    ["New message while another one is selected", {
        OPEN(at_p2);
        PRESS("select"); PRESS("down"); PRESS("select");
        [at_n2, "new", "HQ"] call zrn_phone_fnc_sendMessage;
        ["write message stays selected", zrn_phone_index, 0] EQ;
        PRESS("down"); PRESS("down"); PRESS("down");
        private _id = (zrn_phone_entries select zrn_phone_index) select 3;
        [at_n2, "new", "HQ"] call zrn_phone_fnc_sendMessage;
        ["same one in the list", (zrn_phone_entries select zrn_phone_index) select 3, _id] EQ;
        PRESS("select");
        [at_n2, "new", "HQ"] call zrn_phone_fnc_sendMessage;
        PRESS("clear");
        ["same one after reading", (zrn_phone_entries select zrn_phone_index) select 3, _id] EQ;
        // Clean up for the next test
        {(MESSAGES(at_p2)) deleteAt 0; ((zrn_phone_carried get at_p2) select 2) deleteAt 0} forEach [1, 2, 3];
    }],

    ["Messages while nobody has the phone", {
        closeDialog 0;
        private _count = count MESSAGES(at_p2);
        player removeItem at_p2;
        ["gone", [{!(at_p2 in zrn_phone_carried)}, 5] WAIT] OK;
        ["reached", [at_n2, "later", "HQ"] call zrn_phone_fnc_sendMessage, 1] EQ;
        ["waits on the server", [count MESSAGES(at_p2), count PENDING(at_n2)], [_count, 1]] EQ;
        player addItem at_p2;
        ["back", [{at_p2 in zrn_phone_carried}, 15] WAIT] OK;
        ["arrives a moment later", [{!(at_n2 in zrn_phone_pending) && {(((zrn_phone_carried get at_p2) select 2) param [0, ["", "", ""]]) select 2 == "later"}}, 6] WAIT] OK;
        ["all messages", count ((zrn_phone_carried get at_p2) select 2), _count + 1] EQ;
        ["unread", (((zrn_phone_carried get at_p2) select 2) select 0) select [2, 3] select [0, 1], ["later"]] EQ;
        ["type", (((zrn_phone_carried get at_p2) select 2) select 0) select 4, 2] EQ;
        (MESSAGES(at_p2)) deleteAt 0; ((zrn_phone_carried get at_p2) select 2) deleteAt 0;
    }, 30],

    ["Numbers of scripts and length limit", {
        ["5550177", {}] call zrn_phone_fnc_registerNumber;
        private _text = "";
        for "_i" from 1 to 200 do {_text = _text + "ä"};
        ["zrn_phone_submitMessage", [player, at_p1, "5550177", _text]] call CBA_fnc_serverEvent;
        ["delivered", [{((MESSAGES(at_p1) param [0, ["", ""]]) select 1) == "5550177"}, 4] WAIT] OK;
        ["cut by the server", count toArray ((MESSAGES(at_p1) select 0) select 2), zrn_phone_messageLength] EQ;
        ["5550177"] call zrn_phone_fnc_unregisterNumber;
    }],

    ["Going back and deleting", {
        OPEN(at_p2);
        PRESS("select"); PRESS("down"); PRESS("select");
        ["two messages", [count zrn_phone_entries, zrn_phone_index], [3, 0]] EQ;
        PRESS("down");
        ["sent one first", ROW, "  " + (at_n1 call zrn_phone_fnc_formatNumber)] EQ;
        ["symbol of a delivered message", "message_delivered_ca" in ctrlText (DISP displayCtrl 36)] OK;
        SHOT("delivered");
        PRESS("down"); PRESS("select"); PRESS("select"); PRESS("clear");
        ["back at the message", zrn_phone_state, "read"] EQ;
        PRESS("clear");
        ["back at the list", [zrn_phone_state, zrn_phone_index], ["list", 2]] EQ;
        PRESS("select"); PRESS("select"); PRESS("up");
        PRESS("select");
        ["list after deleting", [zrn_phone_state, count zrn_phone_entries, zrn_phone_index], ["list", 2, 1]] EQ;
        ["deleted on the server", count MESSAGES(at_p2), 1] EQ;
        PRESS("clear");
        ["back at the menu", zrn_phone_state, "menu"] EQ;
        PRESS("clear");
        ["back at the start", [zrn_phone_state, zrn_phone_history], ["idle", []]] EQ;
    }],

    ["Messages from scripts", {
        closeDialog 0;
        {{_x set [4, 1]} forEach ((zrn_phone_carried get _x) select 2)} forEach [at_p1, at_p2];
        private _text = "";
        for "_i" from 1 to 100 do {_text = _text + "word "};
        ["one phone", [player, _text, "HQ"] call zrn_phone_fnc_sendMessage, 1] EQ;
        ["array, each phone once", [[at_n1, at_n2, at_n1, "999", objNull], "Hi", "555 0100"] call zrn_phone_fnc_sendMessage, 2] EQ;
        ["nobody", ["999", "Hi"] call zrn_phone_fnc_sendMessage, 0] EQ;
        ["empty text", [player, ""] call zrn_phone_fnc_sendMessage, 0] EQ;
        ["number without spaces", (MESSAGES(at_p1) select 0) select 1, "5550100"] EQ;
        private _first = [player] call zrn_phone_fnc_getNumber;
        at_first = [at_p1, at_p2] select (_first == at_n2);
        OPEN(at_first);
        uiSleep 0.3;
        ["two new ones", TXT(10), format ["%1: 2", localize "STR_ZRN_Phone_Messages"]] EQ;
        PRESS("select"); PRESS("down"); PRESS("select"); PRESS("down"); PRESS("select");
        ["sender", TXT(10), "HQ"] EQ;
        ["not cut", (zrn_phone_lines select [0, count zrn_phone_lines - 2]) joinString " ", trim _text + " "] EQ;
        ["lines fit", zrn_phone_lines findIf {count _x > 18}, -1] EQ;
        for "_i" from 1 to 200 do {PRESS("down")};
        ["end of the text", zrn_phone_index, count zrn_phone_lines - 4] EQ;
        PRESS("select");
        ["can't be answered", zrn_phone_entries apply {_x select 1}, ["delete"]] EQ;
        PRESS("end");
        ["start screen", zrn_phone_state, "idle"] EQ;
        for "_i" from 1 to 25 do {[player, str _i] call zrn_phone_fnc_sendMessage};
        ["oldest ones are deleted", [count MESSAGES(at_first), count ((zrn_phone_carried get at_first) select 2)], [20, 20]] EQ;
    }, 40],

    ["Contacts", {
        OPEN(at_p1);
        TYPE(at_n2); PRESS("down");
        ["options for a number", zrn_phone_entries apply {_x select 1}, ["call", "write", "save"]] EQ;
        PRESS("clear");
        ["number is still there", zrn_phone_input, at_n2] EQ;
        PRESS("down"); PRESS("up"); PRESS("select");
        ["name", [zrn_phone_state, zrn_phone_isContact], ["text", true]] EQ;
        PRESS("#"); PRESS("2"); PRESS("#"); PRESS("#"); PRESS("6");
        PRESS("select");
        ["saved", [zrn_phone_state, TXT(10), TXT(12)], ["result", "Am", localize "STR_ZRN_Phone_Saved"]] EQ;
        ["not in the profile", profileNamespace getVariable ["zrn_phone_contacts", []], at_contacts] EQ;
        ["on the phone", [{((zrn_phone_carried get at_p1) select 3) isEqualTo [["Am", at_n2]]}, 3] WAIT] OK;
        PRESS("end"); PRESS("select"); PRESS("select");
        ["new contact first", [count zrn_phone_entries, ROW], [2, localize "STR_ZRN_Phone_NewContact"]] EQ;
        PRESS("down");
        SHOT("contacts");
        PRESS("select");
        ["options for a contact", zrn_phone_entries apply {_x select 1}, ["call", "write", "save", "store", "delete"]] EQ;
        PRESS("down"); PRESS("down"); PRESS("down");
        SHOT("card");
        PRESS("select");
        ["stored", [zrn_phone_state, TXT(10), TXT(12)], ["result", "Am", localize "STR_ZRN_Phone_Saved"]] EQ;
        ["in the profile", profileNamespace getVariable ["zrn_phone_contacts", []], [["Am", at_n2]]] EQ;
        uiSleep 0.3;
        ["on the server", ((zrn_phone_sims get at_n1) get "contacts"), [["Am", at_n2, false], ["Am", at_n2, true]]] EQ;
        ["only once in the list", (zrn_phone_carried get at_p1) select 3, [["Am", at_n2]]] EQ;

        // Stays on the phone without the card
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down"); PRESS("select");
        ["can be removed", zrn_phone_entries apply {_x select 1}, ["call", "write", "save", "remove", "delete"]] EQ;
        PRESS("down"); PRESS("down"); PRESS("down"); PRESS("select");
        ["removed", [TXT(10), TXT(12)], ["Am", localize "STR_ZRN_Phone_Removed"]] EQ;
        ["not in the profile anymore", profileNamespace getVariable ["zrn_phone_contacts", []], []] EQ;
        uiSleep 0.3;
        ["still on the phone", ((zrn_phone_sims get at_n1) get "contacts"), [["Am", at_n2, false]]] EQ;

        // The card is full
        zrn_phone_contacts = []; // Not the array in the profile
        for "_i" from 1 to 100 do {zrn_phone_contacts pushBack ["x", str (1000 + _i)]};
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down"); PRESS("select");
        PRESS("down"); PRESS("down"); PRESS("down"); PRESS("select");
        ["full", [TXT(12), count zrn_phone_contacts], [localize "STR_ZRN_Phone_MemoryFull", 100]] EQ;
        zrn_phone_contacts = [];

        // Renaming also changes the card
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down"); PRESS("select");
        PRESS("down"); PRESS("down"); PRESS("down"); PRESS("select");
        uiSleep 0.3;
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down"); PRESS("select");
        PRESS("down"); PRESS("down"); PRESS("select");
        ["old name", TEXT, "Am"] EQ;
        PRESS("6"); PRESS("select");
        ["renamed", zrn_phone_contacts, [["Amm", at_n2]]] EQ;
        uiSleep 0.3;
        ["also on the phone", ((zrn_phone_sims get at_n1) get "contacts"), [["Amm", at_n2, false], ["Amm", at_n2, true]]] EQ;

        // An older savegame still has the contact on the card
        (zrn_phone_sims get at_n1) set ["contacts", [["Amm", at_n2, true], ["Old", "5550199", true]]];
        ["zrn_phone_uploadContacts", [player, at_p1, zrn_phone_contacts]] call CBA_fnc_serverEvent;
        uiSleep 0.3;
        ["stays on the phone", ((zrn_phone_sims get at_n1) get "contacts"), [["Amm", at_n2, true], ["Old", "5550199", false]]] EQ;
        [at_p1, "", "5550199", true] call zrn_phone_fnc_setContact;
        uiSleep 0.3;

        // Contact without a number and as recipient of a message
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("select");
        PRESS("9"); PRESS("select");
        ["asks for the number", zrn_phone_state, "number"] EQ;
        TYPE("5550100"); PRESS("call");
        ["second one", [{count ((zrn_phone_carried get at_p1) select 3) == 2}, 3] WAIT] OK;
        ["still only the first one on the card", zrn_phone_contacts, [["Amm", at_n2]]] EQ;
        ["w", "5550100", true] call zrn_phone_fnc_saveContact;
        ["both on the card", count zrn_phone_contacts, 2] EQ;
        PRESS("end"); PRESS("select"); PRESS("down"); PRESS("select"); PRESS("up"); PRESS("select");
        TYPE("4"); PRESS("call"); PRESS("down");
        ["recipients", [zrn_phone_list, zrn_phone_entries apply {_x select 0}], ["recipients", ["Amm", "w"]]] EQ;
        PRESS("select");
        ["sent", [{zrn_phone_state == "result"}, 5] WAIT] OK;
        ["arrived", ((MESSAGES(at_p2)) select 0) select [1, 2], [at_n1, "g"]] EQ;
    }, 40],

    ["Contacts of the mission and other players", {
        ["added", [player, "HQ Command Center", "0800 5"] call zrn_phone_fnc_addContact, 1] EQ;
        uiSleep 0.3;
        ["cut to 14 characters", (((zrn_phone_carried get at_first) select 3) select {(_x select 1) == "08005"}), [["HQ Command Cen", "08005"]]] EQ;
        ["not in the profile", zrn_phone_contacts findIf {(_x select 1) == "08005"}, -1] EQ;
        ["invalid", [player, "", "1"] call zrn_phone_fnc_addContact, 0] EQ;

        // Somebody else has the phone
        private _sim = zrn_phone_sims get at_n1;
        private _owner = _sim get "owner";
        _sim set ["owner", "somebody"];
        _sim set ["contacts", (_sim get "contacts") select {_x select 2}];
        ["only contacts that exist in this mission", ([at_p1, player] call zrn_phone_fnc_getContacts) select {(_x select 1) in [at_n2, "5550100"]}, [["Amm", at_n2]]] EQ;
        (zrn_phone_carried get at_p1) set [4, false];
        private _profile = +zrn_phone_contacts;
        ["Thief", "123"] call zrn_phone_fnc_saveContact;
        ["profile unchanged", zrn_phone_contacts, _profile] EQ;
        ["no card for others", at_n2 call zrn_phone_fnc_isOnCard, false] EQ;
        ["on the phone", ((_sim get "contacts") select {(_x select 1) == "123"}), [["Thief", "123", false]]] EQ;
        _sim set ["owner", _owner];
        (zrn_phone_carried get at_p1) set [4, true];
        ["zrn_phone_uploadContacts", [player, at_p1, zrn_phone_contacts]] call CBA_fnc_serverEvent;
        uiSleep 0.3;
        ["all of them for the owner", [at_n2, "5550100", "123"] - (([at_p1, player] call zrn_phone_fnc_getContacts) apply {_x select 1}), []] EQ;

        // Contacts of the mission stay when the owner uses another name for them
        [at_n1, "Mission", "777"] call zrn_phone_fnc_addContact;
        [at_p1, "Mine", "777", true] call zrn_phone_fnc_setContact;
        ["only the own name", ([at_p1, player] call zrn_phone_fnc_getContacts) select {(_x select 1) == "777"}, [["Mine", "777"]]] EQ;
        _sim set ["contacts", (_sim get "contacts") select {!(_x select 2) || {(_x select 1) != "777"}}];
        ["still there without the owner", ([at_p1, player] call zrn_phone_fnc_getContacts) select {(_x select 1) == "777"}, [["Mission", "777"]]] EQ;

        // Delete the contact
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down");
        private _number = (zrn_phone_entries select zrn_phone_index) select 1;
        PRESS("select"); PRESS("up"); PRESS("select");
        ["deleted", zrn_phone_result, localize "STR_ZRN_Phone_Deleted"] EQ;
        ["gone in the profile", zrn_phone_contacts findIf {(_x select 1) == _number}, -1] EQ;
        ["gone on the server", (_sim get "contacts") findIf {(_x select 1) == _number}, -1] EQ;

        // Options of a typed number after calling a contact
        PRESS("end"); PRESS("select"); PRESS("select"); PRESS("down"); PRESS("select"); PRESS("select");
        ["calling", zrn_phone_state, "calling"] EQ;
        ["result", [{zrn_phone_state == "result"}, 9] WAIT] OK;
        TYPE("4242"); PRESS("down");
        ["no delete for a number", zrn_phone_entries apply {_x select 1}, ["call", "write", "save"]] EQ;
    }, 50],

    ["Incoming call on the display", {
        private _alert = +zrn_phone_alertSettings;
        zrn_phone_alertSettings = ["ZRN_Beep", 3];
        zrn_phone_unread = createHashMap;
        OPEN(at_p1);
        ["zrn_phone_dial", [player, at_p2, at_n1]] call CBA_fnc_serverEvent;
        ["name", [{TXT(10) == localize "STR_ZRN_Phone_IncomingCall"}, 2] WAIT] OK;
        ["caller", TXT(12), at_n2 call zrn_phone_fnc_getName] EQ;
        uiSleep 1;
        ["ringing", count (zrn_phone_ringing getOrDefault [at_p1, []]), 1] EQ;
        SHOT("incoming");
        PRESS("call");
        uiSleep 0.3;
        ["silenced", [at_p1 in zrn_phone_ringing, at_p1 in zrn_phone_incoming], [false, false]] EQ;
        ["no menu", zrn_phone_state, "idle"] EQ;
        ["another caller would ring", [at_n1] call zrn_phone_fnc_isCalled, false] EQ;
        ["still a missed call", [{count (zrn_phone_unread getOrDefault [at_p1, []]) == 1}, 8] WAIT] OK;
        uiSleep 2;
        ["on the display", TXT(10), format ["%1: 1", localize "STR_ZRN_Phone_Missed"]] EQ;
        ["symbol of a missed call", "call_missed_ca" in ctrlText (DISP displayCtrl 38)] OK;
        zrn_phone_alertSettings = _alert;
        zrn_phone_unread = createHashMap;
        closeDialog 0;
    }, 40],

    ["Random delivery time", {
        zrn_phone_deliveryTime = 3;
        {(zrn_phone_sims get _x) set ["messages", []]} forEach [at_n1, at_n2];
        {(zrn_phone_carried get _x) set [2, []]} forEach [at_p1, at_p2];
        for "_i" from 1 to 4 do {[[at_n1, at_n2], str _i, "HQ"] call zrn_phone_fnc_sendMessage};
        private _fnc_count = {[count MESSAGES(at_p1), count MESSAGES(at_p2)]};
        ["nothing arrives at once", call _fnc_count, [0, 0]] EQ;
        at_times = [];
        private _eh = ["zrn_phone_message", {at_times pushBack diag_frameNo}] call CBA_fnc_addEventHandler;
        ["all arrive", [{count MESSAGES(at_p1) == 4 && {count MESSAGES(at_p2) == 4}}, 8] WAIT] OK;
        ["zrn_phone_message", _eh] call CBA_fnc_removeEventHandler;
        [format ["arrived in frames %1", at_times]] call autotest_fnc_log;
        // Both phones can get theirs in the same frame by chance, but no phone gets several at once
        ["spread over several frames", count (at_times arrayIntersect at_times) >= 4, at_times] OK;
        ["still in order", [at_p1, at_p2] apply {MESSAGES(_x) apply {_x select 2}}, [["4", "3", "2", "1"], ["4", "3", "2", "1"]]] EQ;
        zrn_phone_deliveryTime = 0;
    }, 20],

    ["Friend who joins later", {
        private _number = "87654321";
        (zrn_phone_sims get at_n1) set ["messages", []];
        (zrn_phone_carried get at_p1) set [2, []];
        OPEN(at_p1);
        ["zrn_phone_submitMessage", [player, at_p1, _number, "bis gleich"]] call CBA_fnc_serverEvent;
        ["sent", [{((MESSAGES(at_p1) param [0, ["", ""]]) select 1) == "87654321"}, 4] WAIT] OK;
        ["without a delivery report", (MESSAGES(at_p1) select 0) select 4, 0] EQ;
        ["waits", PENDING(_number) apply {_x select [0, 2]}, [[at_n1, "bis gleich"]]] EQ;
        PRESS("select"); PRESS("down"); PRESS("select"); PRESS("down");
        ["symbol of a sent message", "message_sent_ca" in ctrlText (DISP displayCtrl 36)] OK;
        SHOT("waiting");

        // Contacts who are not here can't be reached, everybody else doesn't exist
        [player, "Freund", _number] call zrn_phone_fnc_addContact;
        [player, "Freund", _number] call zrn_phone_fnc_addContact;
        private _first = [player] call zrn_phone_fnc_getNumber;
        private _device = (zrn_phone_sims get _first) get "device";
        OPEN(_device);
        TYPE(_number); PRESS("call");
        ["result", [{zrn_phone_state == "result"}, 8] WAIT] OK;
        ["friend is not reachable", zrn_phone_result, localize "STR_ZRN_Phone_Unreachable"] EQ;

        // Now the friend gets a phone
        OPEN(at_p1);
        PRESS("select"); PRESS("down"); PRESS("select");
        at_friend = [_number] call zrn_phone_fnc_createDevice;
        player addItem at_friend;
        ["phone is there", [{at_friend in zrn_phone_carried}, 10] WAIT] OK;
        ["message arrives", [{(((zrn_phone_carried get at_friend) select 2) param [0, ["", "", ""]]) select 2 == "bis gleich"}, 6] WAIT] OK;
        ["delivery report", [{((MESSAGES(at_p1) select 0) select 4) == 3}, 2] WAIT] OK;
        ["also in the open list", "message_delivered_ca" in ctrlText (DISP displayCtrl 36)] OK;
        ["nothing left", _number in zrn_phone_pending, false] EQ;

        // Too many messages
        player removeItem at_friend;
        ["gone", [{!(at_friend in zrn_phone_carried)}, 5] WAIT] OK;
        for "_i" from 1 to 25 do {[_number, str _i, "HQ"] call zrn_phone_fnc_sendMessage};
        ["only the newest ones are kept", [count PENDING(_number), (PENDING(_number) select 0) select 1], [20, "6"]] EQ;
        zrn_phone_pending deleteAt _number;
        closeDialog 0;
    }, 60],

    // Own test, so that it also runs if another one was aborted
    ["Restore the contacts of the player", {
        closeDialog 0;
        zrn_phone_contacts = at_contacts;
        profileNamespace setVariable ["zrn_phone_contacts", at_contacts];
        saveProfileNamespace;
        ["restored", profileNamespace getVariable ["zrn_phone_contacts", []], at_contacts] EQ;
        zrn_phone_draft = ["", []];
        CLEAN;
    }]
]
