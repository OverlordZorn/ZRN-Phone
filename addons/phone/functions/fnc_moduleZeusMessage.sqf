#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Zeus module function to send a message to the phones of units.
 *
 * Arguments:
 * 0: Units <ARRAY>
 * 1: Text <STRING>
 * 2: Name or number of the sender <STRING>
 *
 * Return Value:
 * None
 *
 * Example:
 * [[bob, kevin], "Return to base", "HQ"] call zrn_phone_fnc_moduleZeusMessage
 *
 * Public: No
 */

params ["_units", "_text", "_sender"];
TRACE_3("params",_units,_text,_sender);

if (trim _text == "") exitWith {
    [LSTRING(ZeusMessage_NoText)] call ACEFUNC(zeus,showMessage);
};

// The server answers with the number of phones
[QGVAR(sendMessage), [_units, _text, _sender, player]] call CBA_fnc_serverEvent;
