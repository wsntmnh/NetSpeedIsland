# -*- coding: utf-8 -*-
"""生成 NetSpeed.xcodeproj（主 App + Live Activity Widget 扩展，手写 pbxproj）。"""
import os

APP = "NetSpeed"
WIDGET = "NetSpeedWidget"

APP_FILES = ["NetSpeedApp.swift", "ContentView.swift", "SpeedMonitor.swift",
             "SpeedAttributes.swift", "Theme.swift"]
WIDGET_FILES = ["NetSpeedWidget.swift", "SpeedAttributes.swift"]
APP_RESOURCES = ["Assets.xcassets"]

def uid(prefix, i):
    return f"{prefix}{i:022d}"

out = []
w = out.append
w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")

APP_TARGET = uid("AP", 1)
WG_TARGET = uid("AP", 2)
PROJECT = uid("AP", 3)
APP_PRODUCT = uid("FR", 90)
WG_PRODUCT = uid("FR", 91)

# ---------- PBXBuildFile ----------
w("\n/* Begin PBXBuildFile section */")
idx = 0
for f in APP_FILES:
    idx += 1
    w(f'\t\t{uid("AA", idx)} /* {f} in Sources */ = {{isa = PBXBuildFile; fileRef = {uid("FR", idx)} /* {f} */; }};')
for f in WIDGET_FILES:
    idx += 1
    w(f'\t\t{uid("AA", idx)} /* {f} in Sources (widget) */ = {{isa = PBXBuildFile; fileRef = {uid("FR", idx)} /* {f} */; }};')
for f in APP_RESOURCES:
    idx += 1
    w(f'\t\t{uid("AA", idx)} /* {f} in Resources */ = {{isa = PBXBuildFile; fileRef = {uid("FR", idx)} /* {f} */; }};')
EMBED_BUILD = uid("AA", 95)
w(f'\t\t{EMBED_BUILD} /* {WIDGET}.appex in Embed Foundation Extensions */ = {{isa = PBXBuildFile; fileRef = {WG_PRODUCT} /* {WIDGET}.appex */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};')
w("/* End PBXBuildFile section */")

# ---------- PBXFileReference ----------
w("\n/* Begin PBXFileReference section */")
idx = 0
for f in APP_FILES:
    idx += 1
    w(f'\t\t{uid("FR", idx)} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f}; sourceTree = "<group>"; }};')
for f in WIDGET_FILES:
    idx += 1
    path = "../NetSpeed/SpeedAttributes.swift" if f == "SpeedAttributes.swift" else f
    w(f'\t\t{uid("FR", idx)} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = {f}; path = {path}; sourceTree = "<group>"; }};')
for f in APP_RESOURCES:
    idx += 1
    w(f'\t\t{uid("FR", idx)} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {f}; sourceTree = "<group>"; }};')
w(f'\t\t{uid("FR", 80)} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};')
w(f'\t\t{uid("FR", 81)} /* Info.plist (widget) */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};')
w(f'\t\t{APP_PRODUCT} /* {APP}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {APP}.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
w(f'\t\t{WG_PRODUCT} /* {WIDGET}.appex */ = {{isa = PBXFileReference; explicitFileType = "wrapper.app-extension"; includeInIndex = 0; path = {WIDGET}.appex; sourceTree = BUILT_PRODUCTS_DIR; }};')
w("/* End PBXFileReference section */")

# ---------- 阶段 ID ----------
P_APP_SRC = uid("PH", 1)
P_APP_FRK = uid("PH", 2)
P_APP_RES = uid("PH", 3)
P_APP_EMB = uid("PH", 4)
P_WG_SRC = uid("PH", 5)
P_WG_FRK = uid("PH", 6)
P_WG_RES = uid("PH", 7)

# ---------- Frameworks ----------
w("\n/* Begin PBXFrameworksBuildPhase section */")
for pid in (P_APP_FRK, P_WG_FRK):
    w(f'\t\t{pid} /* Frameworks */ = {{')
    w("\t\t\tisa = PBXFrameworksBuildPhase;")
    w("\t\t\tbuildActionMask = 2147483647;")
    w("\t\t\tfiles = (")
    w("\t\t\t);")
    w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
    w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")

# ---------- Groups ----------
G_ROOT = uid("GR", 1)
G_APP = uid("GR", 2)
G_WG = uid("GR", 3)
G_PRODUCTS = uid("GR", 4)
w("\n/* Begin PBXGroup section */")
w(f'\t\t{G_ROOT} = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{G_APP} /* {APP} */,')
w(f'\t\t\t\t{G_WG} /* {WIDGET} */,')
w(f'\t\t\t\t{G_PRODUCTS} /* Products */,')
w("\t\t\t);")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{G_APP} /* {APP} */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
idx = 0
for f in APP_FILES:
    idx += 1
    w(f'\t\t\t\t{uid("FR", idx)} /* {f} */,')
for f in APP_RESOURCES:
    idx += 1
    w(f'\t\t\t\t{uid("FR", idx)} /* {f} */,')
w(f'\t\t\t\t{uid("FR", 80)} /* Info.plist */,')
w("\t\t\t);")
w(f'\t\t\tpath = {APP};')
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{G_WG} /* {WIDGET} */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
base = len(APP_FILES)
for f in WIDGET_FILES:
    base += 1
    w(f'\t\t\t\t{uid("FR", base)} /* {f} */,')
w(f'\t\t\t\t{uid("FR", 81)} /* Info.plist */,')
w("\t\t\t);")
w(f'\t\t\tpath = {WIDGET};')
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{G_PRODUCTS} /* Products */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{APP_PRODUCT} /* {APP}.app */,')
w(f'\t\t\t\t{WG_PRODUCT} /* {WIDGET}.appex */,')
w("\t\t\t);")
w("\t\t\tname = Products;")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w("/* End PBXGroup section */")

# ---------- Native targets ----------
CFG_APP_LIST = uid("CL", 2)
CFG_WG_LIST = uid("CL", 3)
w("\n/* Begin PBXNativeTarget section */")
w(f'\t\t{APP_TARGET} /* {APP} */ = {{')
w("\t\t\tisa = PBXNativeTarget;")
w(f'\t\t\tbuildConfigurationList = {CFG_APP_LIST} /* Build configuration list for PBXNativeTarget "{APP}" */;')
w("\t\t\tbuildPhases = (")
w(f'\t\t\t\t{P_APP_SRC} /* Sources */,')
w(f'\t\t\t\t{P_APP_FRK} /* Frameworks */,')
w(f'\t\t\t\t{P_APP_RES} /* Resources */,')
w(f'\t\t\t\t{P_APP_EMB} /* Embed Foundation Extensions */,')
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w(f'\t\t\t\t{uid("TD", 1)} /* PBXTargetDependency */,')
w("\t\t\t);")
w(f'\t\t\tname = {APP};')
w(f'\t\t\tproductName = {APP};')
w(f'\t\t\tproductReference = {APP_PRODUCT} /* {APP}.app */;')
w('\t\t\tproductType = "com.apple.product-type.application";')
w("\t\t};")
w(f'\t\t{WG_TARGET} /* {WIDGET} */ = {{')
w("\t\t\tisa = PBXNativeTarget;")
w(f'\t\t\tbuildConfigurationList = {CFG_WG_LIST} /* Build configuration list for PBXNativeTarget "{WIDGET}" */;')
w("\t\t\tbuildPhases = (")
w(f'\t\t\t\t{P_WG_SRC} /* Sources */,')
w(f'\t\t\t\t{P_WG_FRK} /* Frameworks */,')
w(f'\t\t\t\t{P_WG_RES} /* Resources */,')
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w(f'\t\t\tname = {WIDGET};')
w(f'\t\t\tproductName = {WIDGET};')
w(f'\t\t\tproductReference = {WG_PRODUCT} /* {WIDGET}.appex */;')
w('\t\t\tproductType = "com.apple.product-type.app-extension";')
w("\t\t};")
w("/* End PBXNativeTarget section */")

# ---------- Project ----------
CFG_PROJ_LIST = uid("CL", 1)
w("\n/* Begin PBXProject section */")
w(f'\t\t{PROJECT} /* Project object */ = {{')
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
w("\t\t\t\tLastUpgradeCheck = 1500;")
w("\t\t\t\tTargetAttributes = {")
w(f'\t\t\t\t\t{APP_TARGET} = {{')
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w(f'\t\t\t\t\t{WG_TARGET} = {{')
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f'\t\t\tbuildConfigurationList = {CFG_PROJ_LIST} /* Build configuration list for PBXProject "{APP}" */;')
w('\t\t\tcompatibilityVersion = "Xcode 14.0";')
w('\t\t\tdevelopmentRegion = "zh-Hans";')
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w('\t\t\t\t"zh-Hans",')
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f'\t\t\tmainGroup = {G_ROOT};')
w(f'\t\t\tproductRefGroup = {G_PRODUCTS} /* Products */;')
w('\t\t\tprojectDirPath = "";')
w('\t\t\tprojectRoot = "";')
w("\t\t\ttargets = (")
w(f'\t\t\t\t{APP_TARGET} /* {APP} */,')
w(f'\t\t\t\t{WG_TARGET} /* {WIDGET} */,')
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

# ---------- Resources ----------
w("\n/* Begin PBXResourcesBuildPhase section */")
w(f'\t\t{P_APP_RES} /* Resources */ = {{')
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
idx = len(APP_FILES) + len(WIDGET_FILES)
for f in APP_RESOURCES:
    idx += 1
    w(f'\t\t\t\t{uid("AA", idx)} /* {f} in Resources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w(f'\t\t{P_WG_RES} /* Resources */ = {{')
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")

# ---------- Sources ----------
w("\n/* Begin PBXSourcesBuildPhase section */")
w(f'\t\t{P_APP_SRC} /* Sources */ = {{')
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for i, f in enumerate(APP_FILES, start=1):
    w(f'\t\t\t\t{uid("AA", i)} /* {f} in Sources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w(f'\t\t{P_WG_SRC} /* Sources */ = {{')
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for i, f in enumerate(WIDGET_FILES, start=len(APP_FILES) + 1):
    w(f'\t\t\t\t{uid("AA", i)} /* {f} in Sources (widget) */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")

# ---------- Copy files (embed appex) ----------
w("\n/* Begin PBXCopyFilesBuildPhase section */")
w(f'\t\t{P_APP_EMB} /* Embed Foundation Extensions */ = {{')
w("\t\t\tisa = PBXCopyFilesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w('\t\t\tdstPath = "";')
w("\t\t\tdstSubfolderSpec = 13;")
w("\t\t\tfiles = (")
w(f'\t\t\t\t{EMBED_BUILD} /* {WIDGET}.appex in Embed Foundation Extensions */,')
w("\t\t\t);")
w('\t\t\tname = "Embed Foundation Extensions";')
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXCopyFilesBuildPhase section */")

# ---------- Target dependency ----------
w("\n/* Begin PBXTargetDependency section */")
w(f'\t\t{uid("TD", 1)} /* PBXTargetDependency */ = {{')
w("\t\t\tisa = PBXTargetDependency;")
w(f'\t\t\ttarget = {WG_TARGET} /* {WIDGET} */;')
w(f'\t\t\ttargetProxy = {uid("PX", 1)} /* PBXContainerItemProxy */;')
w("\t\t};")
w("/* End PBXTargetDependency section */")

w("\n/* Begin PBXContainerItemProxy section */")
w(f'\t\t{uid("PX", 1)} /* PBXContainerItemProxy */ = {{')
w("\t\t\tisa = PBXContainerItemProxy;")
w(f'\t\t\tcontainerPortal = {PROJECT} /* Project object */;')
w("\t\t\tproxyType = 1;")
w(f'\t\t\tremoteGlobalIDString = {WG_TARGET};')
w(f'\t\t\tremoteInfo = {WIDGET};')
w("\t\t};")
w("/* End PBXContainerItemProxy section */")

# ---------- 编译配置 ----------
COMMON = '''\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.2;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;'''

APP_SETTINGS = '''\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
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
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.netspeed;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;'''

WG_SETTINGS = '''\t\t\t\tAPPLICATION_EXTENSION_API_ONLY = YES;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 1;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = NetSpeedWidget/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "网速岛小组件";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.2;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t\t"@executable_path/../../Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.0.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.netspeed.widget;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSKIP_INSTALL = YES;
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;'''

w("\n/* Begin XCBuildConfiguration section */")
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

def emit_config(config_id, name, settings, extra=None):
    w(f'\t\t{config_id} /* {name} */ = {{')
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    w(settings)
    if extra:
        w(extra)
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")

emit_config(uid("XF", 1), "Debug", COMMON, DEBUG_EXTRA)
emit_config(uid("XF", 2), "Release", COMMON, RELEASE_EXTRA)
emit_config(uid("XF", 3), "Debug", APP_SETTINGS)
emit_config(uid("XF", 4), "Release", APP_SETTINGS)
emit_config(uid("XF", 5), "Debug", WG_SETTINGS)
emit_config(uid("XF", 6), "Release", WG_SETTINGS)

w("/* End XCBuildConfiguration section */")

w("\n/* Begin XCConfigurationList section */")
w(f'\t\t{CFG_PROJ_LIST} /* Build configuration list for PBXProject "{APP}" */ = {{')
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f'\t\t\t\t{uid("XF", 1)} /* Debug */,')
w(f'\t\t\t\t{uid("XF", 2)} /* Release */,')
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w(f'\t\t{CFG_APP_LIST} /* Build configuration list for PBXNativeTarget "{APP}" */ = {{')
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f'\t\t\t\t{uid("XF", 3)} /* Debug */,')
w(f'\t\t\t\t{uid("XF", 4)} /* Release */,')
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w(f'\t\t{CFG_WG_LIST} /* Build configuration list for PBXNativeTarget "{WIDGET}" */ = {{')
w("\t\t\tisa = XCConfigurationList;")
w("\t\t\tbuildConfigurations = (")
w(f'\t\t\t\t{uid("XF", 5)} /* Debug */,')
w(f'\t\t\t\t{uid("XF", 6)} /* Release */,')
w("\t\t\t);")
w("\t\t\tdefaultConfigurationIsVisible = 0;")
w("\t\t\tdefaultConfigurationName = Release;")
w("\t\t};")
w("/* End XCConfigurationList section */")

w("\t};")
w(f'\trootObject = {PROJECT} /* Project object */;')
w("}")

root = os.path.join(os.path.dirname(__file__), "..")
proj_dir = os.path.join(root, f"{APP}.xcodeproj")
os.makedirs(proj_dir, exist_ok=True)
open(os.path.join(proj_dir, "project.pbxproj"), "w").write("\n".join(out) + "\n")
print("pbxproj written", os.path.getsize(os.path.join(proj_dir, "project.pbxproj")))
