# -*- coding: utf-8 -*-
"""生成 NetSpeed.xcodeproj（主 App + Live Activity Widget 扩展，手写 pbxproj）。"""
import os
import re

APP = "NetSpeed"
WIDGET = "NetSpeedWidget"

APP_FILES = ["NetSpeedApp.swift", "ContentView.swift", "SpeedMonitor.swift",
             "SpeedTest.swift", "IPInfo.swift", "SpeedAttributes.swift", "Theme.swift"]
WIDGET_ONLY = ["NetSpeedWidget.swift"]
SHARED = "SpeedAttributes.swift"
APP_RESOURCES = ["Assets.xcassets"]

def u(prefix, i):
    return f"{prefix}{i:022d}"

out = []
w = out.append

ID = {
    "project": u("PJ", 1),
    "app_target": u("TA", 1),
    "wg_target": u("TA", 2),
    "app_product": u("PR", 1),
    "wg_product": u("PR", 2),
    "root_group": u("GR", 1),
    "app_group": u("GR", 2),
    "wg_group": u("GR", 3),
    "products_group": u("GR", 4),
    "app_src": u("PH", 1),
    "app_frk": u("PH", 2),
    "app_res": u("PH", 3),
    "app_emb": u("PH", 4),
    "wg_src": u("PH", 5),
    "wg_frk": u("PH", 6),
    "wg_res": u("PH", 7),
    "dep": u("TD", 1),
    "proxy": u("PX", 1),
    "proj_cfg_list": u("CL", 1),
    "app_cfg_list": u("CL", 2),
    "wg_cfg_list": u("CL", 3),
    "proj_dbg": u("XC", 1),
    "proj_rel": u("XC", 2),
    "app_dbg": u("XC", 3),
    "app_rel": u("XC", 4),
    "wg_dbg": u("XC", 5),
    "wg_rel": u("XC", 6),
    "embed_build": u("BF", 99),
}
for i, f in enumerate(APP_FILES, 1):
    ID[f"fref_app_{f}"] = u("FA", i)
    ID[f"bf_app_{f}"] = u("BA", i)
ID[f"fref_wg_{WIDGET_ONLY[0]}"] = u("FW", 101)
ID[f"bf_wg_{WIDGET_ONLY[0]}"] = u("BW", 101)
ID[f"fref_wg_{SHARED}"] = u("FW", 102)
ID[f"bf_wg_{SHARED}"] = u("BW", 102)
ID["fref_app_plist"] = u("FP", 1)
ID["fref_wg_plist"] = u("FP", 2)
for i, f in enumerate(APP_RESOURCES, 1):
    ID[f"fref_res_{f}"] = u("FC", i)
    ID[f"bf_res_{f}"] = u("BC", i)

w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")

w("\n/* Begin PBXBuildFile section */")
for f in APP_FILES:
    w(f'\t\t{ID[f"bf_app_{f}"]} /* {f} in Sources */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_app_{f}"]} /* {f} */; }};')
w(f'\t\t{ID[f"bf_wg_{WIDGET_ONLY[0]}"]} /* {WIDGET_ONLY[0]} in Sources */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_wg_{WIDGET_ONLY[0]}"]} /* {WIDGET_ONLY[0]} */; }};')
w(f'\t\t{ID[f"bf_wg_{SHARED}"]} /* {SHARED} in Sources (widget) */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_wg_{SHARED}"]} /* {SHARED} */; }};')
for f in APP_RESOURCES:
    w(f'\t\t{ID[f"bf_res_{f}"]} /* {f} in Resources */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_res_{f}"]} /* {f} */; }};')
w(f'\t\t{ID["embed_build"]} /* {WIDGET}.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {ID["wg_product"]} /* {WIDGET}.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};')
w("/* End PBXBuildFile section */")

w("\n/* Begin PBXFileReference section */")
for f in APP_FILES:
    w(f'\t\t{ID[f"fref_app_{f}"]} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f}; sourceTree = "<group>"; }};')
w(f'\t\t{ID[f"fref_wg_{WIDGET_ONLY[0]}"]} /* {WIDGET_ONLY[0]} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {WIDGET_ONLY[0]}; sourceTree = "<group>"; }};')
w(f'\t\t{ID["fref_wg_" + SHARED]} /* {SHARED} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = {SHARED}; path = ../{APP}/{SHARED}; sourceTree = "<group>"; }};')
for f in APP_RESOURCES:
    w(f'\t\t{ID[f"fref_res_{f}"]} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {f}; sourceTree = "<group>"; }};')
w(f'\t\t{ID["fref_app_plist"]} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};')
w(f'\t\t{ID["fref_wg_plist"]} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};')
w(f'\t\t{ID["app_product"]} /* {APP}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {APP}.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
w(f'\t\t{ID["wg_product"]} /* {WIDGET}.appex */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = {WIDGET}.appex; sourceTree = BUILT_PRODUCTS_DIR; }};')
w("/* End PBXFileReference section */")

w("\n/* Begin PBXFrameworksBuildPhase section */")
for key in ("app_frk", "wg_frk"):
    w(f'\t\t{ID[key]} /* Frameworks */ = {{')
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")

w("\n/* Begin PBXGroup section */")
w(f'\t\t{ID["root_group"]} = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{ID["app_group"]} /* {APP} */,')
w(f'\t\t\t\t{ID["wg_group"]} /* {WIDGET} */,')
w(f'\t\t\t\t{ID["products_group"]} /* Products */,')
w("\t\t\t);")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{ID["app_group"]} /* {APP} */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
for f in APP_FILES:
    w(f'\t\t\t\t{ID[f"fref_app_{f}"]} /* {f} */,')
for f in APP_RESOURCES:
    w(f'\t\t\t\t{ID[f"fref_res_{f}"]} /* {f} */,')
w(f'\t\t\t\t{ID["fref_app_plist"]} /* Info.plist */,')
w("\t\t\t);")
w(f"\t\t\tpath = {APP};")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{ID["wg_group"]} /* {WIDGET} */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{ID[f"fref_wg_{WIDGET_ONLY[0]}"]} /* {WIDGET_ONLY[0]} */,')
w(f'\t\t\t\t{ID["fref_wg_" + SHARED]} /* {SHARED} */,')
w(f'\t\t\t\t{ID["fref_wg_plist"]} /* Info.plist */,')
w("\t\t\t);")
w(f"\t\t\tpath = {WIDGET};")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{ID["products_group"]} /* Products */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{ID["app_product"]} /* {APP}.app */,')
w(f'\t\t\t\t{ID["wg_product"]} /* {WIDGET}.appex */,')
w("\t\t\t);")
w("\t\t\tname = Products;")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w("/* End PBXGroup section */")

w("\n/* Begin PBXNativeTarget section */")
w(f'\t\t{ID["app_target"]} /* {APP} */ = {{')
w("\t\t\tisa = PBXNativeTarget;")
w(f'\t\t\tbuildConfigurationList = {ID["app_cfg_list"]};')
w("\t\t\tbuildPhases = (")
w(f'\t\t\t\t{ID["app_src"]} /* Sources */,')
w(f'\t\t\t\t{ID["app_frk"]} /* Frameworks */,')
w(f'\t\t\t\t{ID["app_res"]} /* Resources */,')
w(f'\t\t\t\t{ID["app_emb"]} /* Embed Foundation Extensions */,')
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w(f'\t\t\t\t{ID["dep"]} /* PBXTargetDependency */,')
w("\t\t\t);")
w(f"\t\t\tname = {APP};")
w(f"\t\t\tproductName = {APP};")
w(f'\t\t\tproductReference = {ID["app_product"]} /* {APP}.app */;')
w('\t\t\tproductType = "com.apple.product-type.application";')
w("\t\t};")
w(f'\t\t{ID["wg_target"]} /* {WIDGET} */ = {{')
w("\t\t\tisa = PBXNativeTarget;")
w(f'\t\t\tbuildConfigurationList = {ID["wg_cfg_list"]};')
w("\t\t\tbuildPhases = (")
w(f'\t\t\t\t{ID["wg_src"]} /* Sources */,')
w(f'\t\t\t\t{ID["wg_frk"]} /* Frameworks */,')
w(f'\t\t\t\t{ID["wg_res"]} /* Resources */,')
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w(f"\t\t\tname = {WIDGET};")
w(f"\t\t\tproductName = {WIDGET};")
w(f'\t\t\tproductReference = {ID["wg_product"]} /* {WIDGET}.appex */;')
w('\t\t\tproductType = "com.apple.product-type.app-extension";')
w("\t\t};")
w("/* End PBXNativeTarget section */")

w("\n/* Begin PBXProject section */")
w(f'\t\t{ID["project"]} = {{')
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
w("\t\t\t\tLastUpgradeCheck = 1500;")
w("\t\t\t\tTargetAttributes = {")
w(f'\t\t\t\t\t{ID["app_target"]} = {{')
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w(f'\t\t\t\t\t{ID["wg_target"]} = {{')
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f'\t\t\tbuildConfigurationList = {ID["proj_cfg_list"]};')
w('\t\t\tcompatibilityVersion = "Xcode 14.0";')
w('\t\t\tdevelopmentRegion = "zh-Hans";')
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w('\t\t\t\t"zh-Hans",')
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f'\t\t\tmainGroup = {ID["root_group"]};')
w(f'\t\t\tproductRefGroup = {ID["products_group"]} /* Products */;')
w('\t\t\tprojectDirPath = "";')
w('\t\t\tprojectRoot = "";')
w("\t\t\ttargets = (")
w(f'\t\t\t\t{ID["app_target"]} /* {APP} */,')
w(f'\t\t\t\t{ID["wg_target"]} /* {WIDGET} */,')
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

w("\n/* Begin PBXResourcesBuildPhase section */")
for key in ("app_res", "wg_res"):
    w(f'\t\t{ID[key]} /* Resources */ = {{')
    w("\t\t\tisa = PBXResourcesBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    if key == "app_res":
        for f in APP_RESOURCES:
            w(f'\t\t\t\t{ID[f"bf_res_{f}"]} /* {f} in Resources */,')
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")

w("\n/* Begin PBXSourcesBuildPhase section */")
w(f'\t\t{ID["app_src"]} /* Sources */ = {{')
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for f in APP_FILES:
    w(f'\t\t\t\t{ID[f"bf_app_{f}"]} /* {f} in Sources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w(f'\t\t{ID["wg_src"]} /* Sources */ = {{')
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w(f'\t\t\t\t{ID[f"bf_wg_{WIDGET_ONLY[0]}"]} /* {WIDGET_ONLY[0]} in Sources */,')
w(f'\t\t\t\t{ID[f"bf_wg_{SHARED}"]} /* {SHARED} in Sources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")

w("\n/* Begin PBXCopyFilesBuildPhase section */")
w(f'\t\t{ID["app_emb"]} /* Embed Foundation Extensions */ = {{')
w("\t\t\tisa = PBXCopyFilesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w('\t\t\tdstPath = "";')
w("\t\t\tdstSubfolderSpec = 13;")
w("\t\t\tfiles = (")
w(f'\t\t\t\t{ID["embed_build"]} /* {WIDGET}.appex in Embed Foundation Extensions */,')
w("\t\t\t);")
w('\t\t\tname = "Embed Foundation Extensions";')
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXCopyFilesBuildPhase section */")

w("\n/* Begin PBXTargetDependency section */")
w(f'\t\t{ID["dep"]} /* PBXTargetDependency */ = {{')
w("\t\t\tisa = PBXTargetDependency;")
w(f'\t\t\ttarget = {ID["wg_target"]} /* {WIDGET} */;')
w(f'\t\t\ttargetProxy = {ID["proxy"]} /* PBXContainerItemProxy */;')
w("\t\t};")
w("/* End PBXTargetDependency section */")

w("\n/* Begin PBXContainerItemProxy section */")
w(f'\t\t{ID["proxy"]} /* PBXContainerItemProxy */ = {{')
w("\t\t\tisa = PBXContainerItemProxy;")
w(f'\t\t\tcontainerPortal = {ID["project"]} /* Project object */;')
w("\t\t\tproxyType = 1;")
w(f'\t\t\tremoteGlobalIDString = {ID["wg_target"]};')
w(f'\t\t\tremoteInfo = {WIDGET};')
w("\t\t};")
w("/* End PBXContainerItemProxy section */")

COMMON = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.2;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;"""

APP_SETTINGS = """\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 4;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = NetSpeed/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "网速岛";
\t\t\t\tINFOPLIST_KEY_LSSupportsOpeningDocumentsInPlace = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = UIInterfaceOrientationPortrait;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.2;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.2.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.netspeed;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;"""

WG_SETTINGS = """\t\t\t\tAPPLICATION_EXTENSION_API_ONLY = YES;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 4;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = NetSpeedWidget/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "网速岛组件";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.2;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t\t"@executable_path/../../Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.2.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.netspeed.widget;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSKIP_INSTALL = YES;
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;"""

DEBUG_EXTRA = """\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";"""
RELEASE_EXTRA = """\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tVALIDATE_PRODUCT = YES;"""

def emit_cfg(cid, name, settings, extra=None):
    w(f'\t\t{cid} /* {name} */ = {{')
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    w(settings)
    if extra:
        w(extra)
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")

w("\n/* Begin XCBuildConfiguration section */")
emit_cfg(ID["proj_dbg"], "Debug", COMMON, DEBUG_EXTRA)
emit_cfg(ID["proj_rel"], "Release", COMMON, RELEASE_EXTRA)
emit_cfg(ID["app_dbg"], "Debug", APP_SETTINGS)
emit_cfg(ID["app_rel"], "Release", APP_SETTINGS)
emit_cfg(ID["wg_dbg"], "Debug", WG_SETTINGS)
emit_cfg(ID["wg_rel"], "Release", WG_SETTINGS)
w("/* End XCBuildConfiguration section */")

w("\n/* Begin XCConfigurationList section */")
for key, dbg, rel, note in (
        ("proj_cfg_list", "proj_dbg", "proj_rel", f'Build configuration list for PBXProject "{APP}"'),
        ("app_cfg_list", "app_dbg", "app_rel", f'Build configuration list for PBXNativeTarget "{APP}"'),
        ("wg_cfg_list", "wg_dbg", "wg_rel", f'Build configuration list for PBXNativeTarget "{WIDGET}"')):
    w(f'\t\t{ID[key]} /* {note} */ = {{')
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f'\t\t\t\t{ID[dbg]} /* Debug */,')
    w(f'\t\t\t\t{ID[rel]} /* Release */,')
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
w("/* End XCConfigurationList section */")

w("\t};")
w(f'\trootObject = {ID["project"]} /* Project object */;')
w("}")

root = os.path.join(os.path.dirname(__file__), "..")
proj_dir = os.path.join(root, f"{APP}.xcodeproj")
os.makedirs(proj_dir, exist_ok=True)
target = os.path.join(proj_dir, "project.pbxproj")
text = "\n".join(out) + "\n"
with open(target, "w") as fp:
    fp.write(text)

ids_defined = set(re.findall(r'^\t\t([A-Z0-9]{24})', text, re.M))
ids_used = set(re.findall(r'\b([A-Z]{2}[0-9]{22})\b', text))
print("pbxproj bytes:", os.path.getsize(target), "objects:", len(ids_defined))
print("undefined refs:", sorted(ids_used - ids_defined))
print("braces:", text.count("{"), text.count("}"))
