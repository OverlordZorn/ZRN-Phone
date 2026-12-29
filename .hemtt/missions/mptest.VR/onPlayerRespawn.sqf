// MP test, every player after a respawn: a neutral phone, like a mission that gives back the start loadout
player addItem "ZRN_Phone";
// the scenario must not lose its players
if ( fileExists "scenario.txt" ) then { player allowDamage false };
["E01", "INFO", format ["respawn | %1 at %2, phones %3", name player, (getPosATL player) apply { round _x }, (items player) select { "ZRN_Phone" in _x }]] call mptest_fnc_log;
