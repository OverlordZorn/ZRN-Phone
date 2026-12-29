#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Connects the player with another one by voice.
 *
 * Arguments:
 * 0: Link ID of the phone <STRING>
 * 1: Other unit <OBJECT>
 *
 * Return Value:
 * None
 *
 * Example:
 * ["zrn_phone_1", otherPlayer] call zrn_phone_fnc_startLinkTFAR
 *
 * Public: No
 */

params ["_linkID", "_otherUnit"];
TRACE_2("params",_linkID,_otherUnit);

GVAR(tfarLink) = [_linkID, ACE_player, _otherUnit];
call FUNC(updateIntercomTFAR);

if (GVAR(tfarPfhID) != -1) exitWith {};

GVAR(tfarPfhID) = [LINKFUNC(updateIntercomTFAR), UPDATE_INTERVAL] call CBA_fnc_addPerFrameHandler;
