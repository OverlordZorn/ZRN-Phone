pt_anna setVariable ["BIS_noCoreConversations", true];
pt_anna disableAI "ALL";
pt_anna allowDamage false;
pt_anna setDir 200;

pt_gate = createVehicle ["Land_BarGate_F", player getPos [12, 330], [], 0, "CAN_COLLIDE"];

// Script numbers: headquarters, gate, somebody who is always busy
["555 0100", {}] call zrn_phone_fnc_registerNumber;
["555 0101", {
    private _open = pt_gate animationPhase "Door_1_rot" < 0.5;
    pt_gate animate ["Door_1_rot", parseNumber _open];
    [["Tor schließt sich", "Tor öffnet sich"] select _open] call pt_fnc_log;
}] call zrn_phone_fnc_registerNumber;
["555 0102", {}, {false}] call zrn_phone_fnc_registerNumber;

["zrn_phone_messaged", pt_fnc_answer] call CBA_fnc_addEventHandler;

[] spawn mptest_fnc_taskServer;
