#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Removes an area that was added with zrn_phone_fnc_addReceptionArea. Must be called on the server.
 *
 * Arguments:
 * 0: ID of the area <NUMBER>
 *
 * Return Value:
 * Area was removed <BOOL>
 *
 * Example:
 * [1] call zrn_phone_fnc_removeReceptionArea
 *
 * Public: Yes
 */

params [["_id", -1, [0]]];

if (!isServer || {isNil {GVAR(receptionAreas) deleteAt _id}}) exitWith {false};

call FUNC(publishBlockedAreas);
call FUNC(updateReception);

true // return
