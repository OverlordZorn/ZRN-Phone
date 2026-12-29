#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Calls an explosive. It rings a few times and is detonated afterwards.
 *
 * Arguments:
 * 0: Unit <OBJECT>
 * 1: Number of the explosive <STRING>
 *
 * Return Value:
 * None
 *
 * Example:
 * [player, "1234"] call zrn_phone_fnc_dialExplosive
 *
 * Public: No
 */

params ["_unit", "_number"];

// ACE Explosives uses this as well, there can only be one call at a time
_unit setVariable [QACEGVAR(explosives,dialing), true, true];

(_number call ACEFUNC(explosives,getSpeedDialExplosive)) params [["_explosive", objNull], "", ["_fuseTime", 0]];

private _ringtone = [];
private _ringTimes = [];
private _endTime = 1.5;

if (!isNull _explosive) then {
    private _config = configOf _explosive;
    (getArray (_config >> QACEGVAR(explosives,callConnectTime))) params [["_connectTimeMin", 1, [0]], ["_connectTimeMax", 8, [0]]];
    private _timingOffset = getNumber (_config >> QACEGVAR(explosives,detonationTimingOffset));

    _ringtone = _config call FUNC(getExplosiveRingtone);
    _ringtone params ["", "_duration", "", "", "", "_pause"];

    private _connectTime = ((ceil random _connectTimeMax) + _connectTimeMin) max 2;
    private _rings = GVAR(explosiveRingsMin) + floor random ((GVAR(explosiveRingsMax) - GVAR(explosiveRingsMin)) max 0 + 1);

    for "_i" from 0 to _rings - 1 do {
        _ringTimes pushBack (_connectTime + _i * (_duration + _pause));
    };

    // Detonates around the end of the last ring
    _endTime = (_ringTimes select -1) + ((_duration - _timingOffset + random (_timingOffset * 2)) max 0.5);
};

TRACE_4("dialing",_explosive,_ringtone,_ringTimes,_endTime);

[{
    params ["_args", "_pfhID"];
    _args params ["_unit", "_explosive", "_fuseTime", "_ringtone", "_ringTimes", "_startTime", "_endTime"];

    private _time = CBA_missionTime - _startTime;

    if (_time >= _endTime) exitWith {
        _pfhID call CBA_fnc_removePerFrameHandler;

        if (!isNull _explosive) then {
            [_unit, -1, [_explosive, _fuseTime], "ACE_Cellphone"] call ACEFUNC(explosives,detonateExplosive);
        };

        // The variable is copied to the new unit after a respawn
        {
            _x setVariable [QACEGVAR(explosives,dialing), nil, true];
        } forEach ([_unit, ACE_player] select {!isNull _x});
    };

    if (_ringTimes isEqualTo [] || {_time < _ringTimes select 0}) exitWith {};

    _ringTimes deleteAt 0;

    if (!isNull _explosive && {[_unit, -1, _explosive, _fuseTime, "ACE_Cellphone"] call ACEFUNC(explosives,checkDetonateHandlers)}) then {
        _ringtone params ["_file", "", "_volume", "_pitch", "_distance"];

        playSound3D [_file, objNull, false, getPosASL _explosive, _volume, _pitch, _distance];
    };
}, 0.1, [_unit, _explosive, _fuseTime, _ringtone, _ringTimes, CBA_missionTime, _endTime]] call CBA_fnc_addPerFrameHandler;

nil
