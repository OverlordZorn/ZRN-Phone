// MP test, server: respawn point, a vehicle, a number registered by script, player tasks, checks, unattended scenario
private _marker = createMarker ["respawn_west", [1704, 5180, 0]];
_marker setMarkerType "respawn_inf";

// for ringing in a vehicle, created at its final place
mptest_car = createVehicle ["B_MRAP_01_F", [1725, 5190, 0], [], 0, "CAN_COLLIDE"];
publicVariable "mptest_car";

// Calls of 555 0100: [arguments of the code, ran on the server, ran scheduled]
mptest_service = [];
mptest_registered = ["555 0100", {
    mptest_service pushBack [_this, isServer, canSuspend];
    ["P03", "INFO", format ["script number | called by %1", _this]] call mptest_fnc_log;
}, { (_this select 3) isEqualTo "mptest" }, "mptest"] call zrn_phone_fnc_registerNumber;

[] spawn mptest_fnc_taskServer;
[] spawn mptest_fnc_runChecks;

// unattended round with two clients (tools\mptest-local.ps1)
if ( fileExists "scenario.txt" ) then { [] spawn mptest_fnc_scenario };
