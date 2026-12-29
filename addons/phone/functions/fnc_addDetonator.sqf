#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Makes the phone of the player work like the cellphone of ACE Explosives for placing explosives.
 * ACE Explosives only knows its own class, so it is added to the list of items ACE keeps for the player until the next change.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * None
 *
 * Example:
 * call zrn_phone_fnc_addDetonator
 *
 * Public: No
 */

if (isNull ACE_player) exitWith {};

// Not a copy for the player
private _items = ACE_player call ACEFUNC(common,uniqueItems);

if (_items findIf {IS_PHONE(_x)} != -1) then {
    _items pushBackUnique "ACE_Cellphone";
};
