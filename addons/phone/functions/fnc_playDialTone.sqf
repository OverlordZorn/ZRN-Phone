#include "..\script_component.hpp"
/*
 * Author: OverlordZorn
 * Repeats the dial tone until the call ends or another one is started.
 *
 * Arguments:
 * None
 *
 * Return Value:
 * None
 *
 * Example:
 * call zrn_phone_fnc_playDialTone
 *
 * Public: No
 */

// Only the caller hears it on the lowest volume, silent and vibrating phones are below that
private _volume = GVAR(alertSettings) select 1;

if (_volume > 1) then {
    private _range = (_volume - 1) * DIAL_TONE_RANGE;
    private _vehicle = objectParent ACE_player;

    // In vehicles only the crew can hear it
    private _listeners = [crew _vehicle, ACE_player nearEntities ["CAManBase", _range]] select (isNull _vehicle);
    _listeners = (_listeners - [ACE_player]) select {_x call ACEFUNC(common,isPlayer)};

    if (_listeners isNotEqualTo []) then {
        [QGVAR(dialTone), [ACE_player, _volume, _range], _listeners] call CBA_fnc_targetEvent;
    };
};

GVAR(sound) = playSoundUI [QPATHTOF(data\sounds\dial_tone.wss), DIAL_TONE_VOLUME];

[{
    if (!(GVAR(state) in [STATE_CALLING, STATE_EXPLOSIVE]) || {GVAR(sound) != _this}) exitWith {};

    call FUNC(playDialTone);
}, GVAR(sound), DIAL_TONE_INTERVAL] call CBA_fnc_waitAndExecute;
