#include "script_component.hpp"

class CfgPatches {
    class PATCH_NAME {
        name = COMPONENT_NAME;
        units[] = {QGVAR(moduleNumber), QGVAR(moduleMessage), QGVAR(moduleContact), QGVAR(moduleCall), QGVAR(moduleObject), QGVAR(moduleReception)};
        weapons[] = {"ACE_Phone"};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {"acex_main", "ace_explosives", "ace_interaction"};
        author = "OverlordZorn";
        authors[] = {"OverlordZorn"};
        url = "https://github.com/OverlordZorn/ACEX-Phone";
        VERSION_CONFIG;
    };
};

#include "ACE_Phone_Apps.hpp"
#include "ACE_Phone_Ringtones.hpp"
#include "Cfg3DEN.hpp"
#include "CfgEventHandlers.hpp"
#include "CfgVehicles.hpp"
#include "CfgWeapons.hpp"
#include "gui.hpp"
