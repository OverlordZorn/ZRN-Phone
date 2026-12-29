// MP test, every player: tasks, checks, and the ready signal for the server.
params ["_player"];

[] spawn mptest_fnc_taskClient;
if ( !isServer ) then { [] spawn mptest_fnc_runChecks };

// Round with real players: everybody gets a phone. The unattended scenario gives them out itself, client 2 needs its
// number first (both clients have the same Steam account)
if !( fileExists "scenario.txt" ) then {
    [] spawn {
        waitUntil { uiSleep 0.5; !isNull player && { local player } && { alive player } };
        if ( (items player) findIf { "ZRN_Phone" in _x } == -1 ) then { player addItem "ZRN_Phone" };
    };
};

// somebody could be typing at this PC during the unattended scenario
if ( fileExists "scenario.txt" ) then { disableUserInput true };

// From here on the server may call functions on this client. A joining player's unit is local to the server for the
// first frames: what the server sends before this signal can go to the wrong machine.
_player setVariable ["mptest_clientUp", true, 2];
