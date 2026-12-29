// Autotest: run every suite once (or only those listed in suites.txt), then end the mission. init3DEN.sqf closes the game afterwards.
// To run the suites again from the debug console:  [] spawn autotest_fnc_runAll;
// To run some suites:                              [["example"]] spawn autotest_fnc_runAll;

if !( isServer ) exitWith {};

// The suites write to the profile of the player: back up what ACE Phone saves there and put it back at the end.
// The backup is in the profile as well. If a run was aborted, the next one restores it first
at_profileKeys = ["zrn_phone_contacts", "zrn_phone_alertSettings", "zrn_phone_snakeBest", "zrn_phone_realAlarm"];
at_fnc_restoreProfile = {
    private _backup = profileNamespace getVariable "at_phoneBackup";
    if ( isNil "_backup" ) exitWith {};
    {
        private _key = _x;
        private _index = _backup findIf { (_x select 0) isEqualTo _key };
        profileNamespace setVariable [_key, if ( _index == -1 ) then { nil } else { +((_backup select _index) select 1) }];
    } forEach at_profileKeys;
    profileNamespace setVariable ["at_phoneBackup", nil];
    saveProfileNamespace;
    private _isSame = at_profileKeys findIf {
        private _key = _x;
        private _index = _backup findIf { (_x select 0) isEqualTo _key };
        (profileNamespace getVariable [_key, "unset"]) isNotEqualTo (if ( _index == -1 ) then { "unset" } else { (_backup select _index) select 1 })
    } == -1;
    diag_log text format ["[ AUTOTEST ]     profile of the player restored: %1", _isSame];
};
call at_fnc_restoreProfile;
private _backup = [];
{
    private _value = profileNamespace getVariable _x;
    if ( !isNil "_value" ) then { _backup pushBack [_x, +[_value] select 0] };
} forEach at_profileKeys;
profileNamespace setVariable ["at_phoneBackup", _backup];
profileNamespace setVariable ["zrn_phone_contacts", []];
saveProfileNamespace;
call zrn_phone_fnc_loadContacts;

[] spawn {
    // let the mission and other mods settle (CBA settings, postInit)
    if ( isClass (configFile >> "CfgPatches" >> "cba_settings") ) then {
        [{ missionNamespace getVariable ["cba_settings_ready", false] }, 60] call autotest_fnc_waitFor;
    };
    uiSleep 1;

    // only some suites: tools\autotest.ps1 -Suite a,b writes their names to suites.txt and deletes it after the run
    private _only = [];
    if ( fileExists "suites.txt" ) then {
        _only = ( (loadFile "suites.txt") splitString (", " + toString [9, 10, 13]) ) select { _x isNotEqualTo "" };
    };

    // somebody could be typing at this PC meanwhile
    disableUserInput true;
    private _failed = [_only] call autotest_fnc_runAll;
    disableUserInput false;
    call at_fnc_restoreProfile;

    // flag for init3DEN.sqf: the editor quits the game once the preview has ended
    uiNamespace setVariable ["autotest_done", true];
    endMission (["LOSER", "END1"] select (_failed isEqualTo 0));

    // uiSleep, not sleep: sleep stops while the game is paused
    uiSleep 10;
    diag_log text "[ AUTOTEST ]     mission still running 10 s after endMission - forcing the end";
    forceEnd;
};
