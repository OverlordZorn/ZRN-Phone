#include "script_component.hpp"

class CfgPatches {
    class ADDON {
        name = COMPONENT_NAME;
        units[] = {QGVAR(moduleNumber), QGVAR(moduleMessage), QGVAR(moduleContact), QGVAR(moduleCall), QGVAR(moduleObject), QGVAR(moduleReception), QGVAR(moduleZeusMessage)};
        weapons[] = {"ZRN_Phone"};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {"zrn_main", "ace_explosives", "ace_interaction", "ace_zeus"};
        author = "OverlordZorn";
        authors[] = {"OverlordZorn"};
        url = "https://github.com/OverlordZorn/ZRN-Phone";
        VERSION_CONFIG;
    };
};

#include "ZRN_Phone_Apps.hpp"
#include "ZRN_Phone_Ringtones.hpp"
#include "Cfg3DEN.hpp"
#include "CfgEventHandlers.hpp"
#include "CfgVehicles.hpp"
#include "CfgWeapons.hpp"
#include "gui.hpp"
#include "RscZeusMessage.hpp"
