#include "script_component.hpp"

class CfgPatches {
    class SUBPATCH_NAME {
        name = COMPONENT_NAME;
        units[] = {};
        weapons[] = {};
        requiredVersion = REQUIRED_VERSION;
        requiredAddons[] = {QUOTE(PATCH_NAME), "crowsEW_spectrum"};
        skipWhenMissingDependencies = 1;
        author = "OverlordZorn";
        authors[] = {"OverlordZorn"};
        url = "https://github.com/OverlordZorn/ACEX-Phone";
        VERSION_CONFIG;

        addonRootClass = QUOTE(PATCH_NAME);
    };
};

#include "CfgEventHandlers.hpp"
