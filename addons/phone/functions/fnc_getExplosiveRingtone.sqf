#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Returns a random ringtone for an explosive.
 * Uses the ringtones of the phone, unless the explosive has its own ones.
 *
 * Arguments:
 * 0: Config of the explosive <CONFIG>
 *
 * Return Value:
 * 0: Sound file <STRING>
 * 1: Duration in seconds <NUMBER>
 * 2: Volume <NUMBER>
 * 3: Pitch <NUMBER>
 * 4: Maximum distance <NUMBER>
 * 5: Pause before the next ring in seconds <NUMBER>
 *
 * Example:
 * (configFile >> "CfgAmmo" >> "IEDUrbanBig_Remote_Ammo") call zrn_phone_fnc_getExplosiveRingtone
 *
 * Public: No
 */

params ["_config"];

// The default ringtone of ACE Explosives is replaced
private _ringtones = getArray (_config >> QACEGVAR(explosives,ringtones)) select {
    !("cellphone_ring.wss" in toLowerANSI (_x select 0))
};

if (_ringtones isNotEqualTo []) exitWith {
    (selectRandom _ringtones) params ["_file", "_duration", ["_volume", 3.15], ["_pitch", 1], ["_distance", 75]];

    [_file, _duration, _volume, _pitch, _distance, RING_PAUSE] // return
};

private _ringtone = configFile >> "ZRN_Phone_Ringtones" >> selectRandom GVAR(ringtones);

[
    getText (_ringtone >> "sound"),
    [_ringtone >> "duration", "NUMBER", 3] call CBA_fnc_getConfigEntry,
    // About as loud as the ringtone of ACE Explosives, 5 is the maximum
    (7.5 * ([_ringtone >> "volume", "NUMBER", 1] call CBA_fnc_getConfigEntry)) min 5,
    1,
    75,
    0
] // return
