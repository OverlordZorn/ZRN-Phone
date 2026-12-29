#include "script_component.hpp"

class CfgPatches {
    class SUBADDON {
        name = COMPONENT_NAME;
        units[] = {};
        weapons[] = {};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {QUOTE(ADDON), "acre_api", "acre_sys_link"};
        skipWhenMissingDependencies = 1;
        author = "OverlordZorn";
        authors[] = {"OverlordZorn"};
        url = "https://github.com/OverlordZorn/ZRN-Phone";
        VERSION_CONFIG;

        addonRootClass = QUOTE(ADDON);
    };
};

#include "ZRN_Phone_VoiceSystems.hpp"
#include "CfgEventHandlers.hpp"
