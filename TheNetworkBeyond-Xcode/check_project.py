#!/usr/bin/env python3
"""Checks The Network Beyond's Xcode project without Xcode.

Run it before every push, and Xcode Cloud runs it after cloning:

    python3 TheNetworkBeyond-Xcode/check_project.py

It catches the mistakes that otherwise show up as a red build on a Mac:
broken object IDs, missing files, schemes or test plans that point at nothing,
version numbers App Store Connect rejects, and an app icon with transparency.
It also guards the privacy answers: the app says it collects no data, so if
networking, tracking or encryption code appears, this fails until the privacy
manifest, Info.plist and App Store answers have been updated.

Standard library only (the icon check needs Pillow and skips without it).
Exit status is 0 when everything passes.

(c) 2026 Bassam S Faraj Jr. All rights reserved.
"""
import json
import plistlib
import re
import sys
import xml.dom.minidom
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent
PROJECT = HERE / "TheNetworkBeyond.xcodeproj"
PBX = PROJECT / "project.pbxproj"
SOURCES = REPO / "TheNetworkBeyond.swiftpm" / "Sources"
PACKAGE = REPO / "TheNetworkBeyond.swiftpm" / "Package.swift"
FRAMEWORK_PROJECT = REPO / "Bassam S Faraj Jr CEO.xcodeproj"

# Code that sends data, tracks people or encrypts. The app does none of it today.
PRIVACY_PATTERNS = {
    r"\bURLSession\b": "URLSession (network calls)",
    r"\bURLRequest\b": "URLRequest (network calls)",
    r"\bNWConnection\b|\bimport Network\b": "Network framework",
    r"\bWKWebView\b|\bimport WebKit\b": "web views",
    r"\bimport CryptoKit\b|\bimport CommonCrypto\b|\bimport Security\b": "encryption APIs",
    r"\bimport AdSupport\b|\bASIdentifierManager\b": "advertising identifier",
    r"\bimport AppTrackingTransparency\b": "tracking permission",
    r"\bCLLocationManager\b|\bimport CoreLocation\b": "location",
    r"\bimport Contacts\b|\bimport Photos\b|\bAVCaptureDevice\b|\bimport HealthKit\b": "personal data",
    r"\bimport FirebaseAnalytics\b|\bimport Mixpanel\b|\bimport Amplitude\b": "analytics SDK",
}

failures = []
passes = 0


def check(ok, message):
    global passes
    if ok:
        passes += 1
    else:
        failures.append(message)
        print(f"FAIL  {message}")


def ids_in(text):
    return set(re.findall(r"\b[0-9A-F]{24}\b", text))


def defined_ids(text):
    return set(re.findall(r"^\t\t([0-9A-F]{24})(?: /\*.*?\*/)? = \{", text, re.M))


def check_pbxproj():
    text = PBX.read_text(encoding="utf-8")
    check(text.startswith("// !$*UTF8*$!"), "project.pbxproj does not start with the UTF-8 marker")
    check(text.count("{") == text.count("}"), "project.pbxproj has unbalanced braces")
    check(text.count("(") == text.count(")"), "project.pbxproj has unbalanced parentheses")
    defined, used = defined_ids(text), ids_in(text)
    # the root group and the project object are defined without a trailing comment
    missing = used - defined
    check(not missing, f"project.pbxproj uses IDs it never defines: {sorted(missing)[:5]}")
    check(len(re.findall(r"productType = ", text)) == 3, "expected three targets (app, unit tests, UI tests)")

    # every synchronized folder exists on disk
    for path in re.findall(r"isa = PBXFileSystemSynchronizedRootGroup;\s*path = \"?([^\";]+)\"?;", text):
        check((HERE / path).is_dir(), f"synchronized folder is missing: {path}")
    check((HERE / "App" / "Info.plist").is_file(), "App/Info.plist is missing")
    check((HERE / "App" / "PrivacyInfo.xcprivacy").is_file(), "App/PrivacyInfo.xcprivacy is missing")

    # Build settings of the app target (the one that names an Info.plist), Debug and Release.
    blocks = re.findall(r"isa = XCBuildConfiguration;\s*buildSettings = \{(.*?)\n\t\t\t\};", text, re.S)
    parsed = [dict(re.findall(r"^\t\t\t\t(\S+) = \"?(.*?)\"?;$", block, re.M)) for block in blocks]
    app = [settings for settings in parsed if "INFOPLIST_FILE" in settings]
    check(len(app) == 2, "expected Debug and Release settings for the app target")
    for key in ("MARKETING_VERSION", "PRODUCT_BUNDLE_IDENTIFIER", "DEVELOPMENT_TEAM", "CURRENT_PROJECT_VERSION"):
        check(len({settings.get(key) for settings in app}) == 1, f"{key} differs between Debug and Release")
    return text, (app[0] if app else {})


def check_versions(settings, pbx_text):
    package = PACKAGE.read_text(encoding="utf-8")
    display = re.search(r'displayVersion:\s*"([^"]+)"', package)
    build = re.search(r'bundleVersion:\s*"([^"]+)"', package)
    bundle = re.search(r'bundleIdentifier:\s*"([^"]+)"', package)
    team = re.search(r'teamIdentifier:\s*"([^"]+)"', package)
    check(bool(display and re.fullmatch(r"\d+(\.\d+){0,2}", display.group(1))),
          "Package.swift displayVersion must be numbers like 0.9 or 1.0 (App Store Connect rejects text)")
    check(bool(build and re.fullmatch(r"\d+(\.\d+){0,2}", build.group(1))), "Package.swift bundleVersion must be numeric")
    check(settings.get("MARKETING_VERSION") == (display.group(1) if display else None),
          "MARKETING_VERSION in the Xcode project and displayVersion in Package.swift differ")
    check(settings.get("PRODUCT_BUNDLE_IDENTIFIER") == (bundle.group(1) if bundle else None),
          "The bundle identifier differs between the Xcode project and Package.swift")
    check(settings.get("DEVELOPMENT_TEAM") == (team.group(1) if team else None),
          "The team ID differs between the Xcode project and Package.swift")
    ios = re.search(r'\.iOS\("([\d.]+)"\)', package)
    targets = set(re.findall(r"IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+);", pbx_text))
    check(bool(ios) and targets == {ios.group(1)},
          f"the iOS version differs between Package.swift ({ios.group(1) if ios else None}) and the Xcode project ({sorted(targets)})")
    check("placeholder" not in package, "Package.swift still uses a placeholder app icon")


def check_scheme(path, pbx_ids):
    name = path.name
    try:
        doc = xml.dom.minidom.parse(str(path))
    except Exception as exc:  # noqa: BLE001 - any parse failure is a finding
        check(False, f"{name} is not valid XML: {exc}")
        return
    for ref in doc.getElementsByTagName("BuildableReference"):
        ident = ref.getAttribute("BlueprintIdentifier")
        check(ident in pbx_ids, f"{name} points at a target that does not exist: {ident}")
    for plan in doc.getElementsByTagName("TestPlanReference"):
        ref = plan.getAttribute("reference").replace("container:", "")
        check((path.parents[3] / ref).is_file(), f"{name} lists a test plan that does not exist: {ref}")


def check_test_plans(pbx_ids):
    classes = set()
    for source in (HERE / "UITests").glob("*.swift"):
        classes |= set(re.findall(r"class (\w+)\s*:", source.read_text(encoding="utf-8")))
    plans = sorted(HERE.glob("*.xctestplan"))
    check(len(plans) >= 5, "expected the Quick, Lab, Sanitizers, Screenshots and Performance test plans")
    for plan in plans:
        try:
            data = json.loads(plan.read_text(encoding="utf-8"))
        except ValueError as exc:
            check(False, f"{plan.name} is not valid JSON: {exc}")
            continue
        check(data.get("version") == 1 and data.get("testTargets"), f"{plan.name} has no test targets")
        names = [c["name"] for c in data.get("configurations", [])]
        check(len(names) == len(set(names)) and names, f"{plan.name} configuration names must be unique")
        for target in data.get("testTargets", []):
            check(target["target"]["identifier"] in pbx_ids, f"{plan.name} points at a missing target")
            for cls in target.get("selectedTests", []) + target.get("skippedTests", []):
                check(cls.split("/")[0] in classes, f"{plan.name} names a test class that does not exist: {cls}")


def check_plists():
    info = plistlib.loads((HERE / "App" / "Info.plist").read_bytes())
    check(info.get("ITSAppUsesNonExemptEncryption") is False,
          "Info.plist must set ITSAppUsesNonExemptEncryption to NO (the app uses no encryption of its own)")
    privacy = plistlib.loads((HERE / "App" / "PrivacyInfo.xcprivacy").read_bytes())
    check(privacy.get("NSPrivacyTracking") is False, "the privacy manifest must say the app does not track")
    check(privacy.get("NSPrivacyCollectedDataTypes") == [], "the privacy manifest says no data is collected")
    reasons = [r for api in privacy.get("NSPrivacyAccessedAPITypes", []) for r in api["NSPrivacyAccessedAPITypeReasons"]]
    check("CA92.1" in reasons, "the privacy manifest must give a reason for using UserDefaults")


def check_assets():
    catalog = SOURCES / "Assets.xcassets"
    for contents in catalog.rglob("Contents.json"):
        try:
            json.loads(contents.read_text(encoding="utf-8"))
        except ValueError as exc:
            check(False, f"{contents.relative_to(REPO)} is not valid JSON: {exc}")
    icon = catalog / "AppIcon.appiconset" / "AppIcon.png"
    check(icon.is_file(), "the app icon file is missing")
    try:
        from PIL import Image
    except ImportError:
        print("skip  icon size check (Pillow is not installed)")
        return
    if icon.is_file():
        image = Image.open(icon)
        check(image.size == (1024, 1024), f"the app icon must be 1024 x 1024, not {image.size}")
        check(image.mode in ("RGB", "L"), f"the app icon must have no transparency (mode {image.mode})")


def check_privacy_claims():
    for source in sorted(SOURCES.rglob("*.swift")):
        text = source.read_text(encoding="utf-8")
        for pattern, what in PRIVACY_PATTERNS.items():
            if re.search(pattern, text):
                check(False, f"{source.relative_to(REPO)} uses {what}. The app says it collects no data and "
                             "uses no encryption: update PrivacyInfo.xcprivacy, Info.plist, the App Store privacy "
                             "answers and TestFlight/PRIVACY-POLICY.md first, then adjust PRIVACY_PATTERNS here.")


def main():
    text, settings = check_pbxproj()
    pbx_ids = defined_ids(text)
    check_versions(settings, text)
    for scheme in sorted((PROJECT / "xcshareddata" / "xcschemes").glob("*.xcscheme")):
        check_scheme(scheme, pbx_ids)
    check(len(list((PROJECT / "xcshareddata" / "xcschemes").glob("*.xcscheme"))) >= 2, "expected the app and performance schemes")
    check_test_plans(pbx_ids)
    check_plists()
    check_assets()
    check_privacy_claims()

    if FRAMEWORK_PROJECT.is_dir():
        framework_pbx = (FRAMEWORK_PROJECT / "project.pbxproj").read_text(encoding="utf-8")
        schemes = list((FRAMEWORK_PROJECT / "xcshareddata" / "xcschemes").glob("*.xcscheme"))
        check(bool(schemes), "the framework project has no shared scheme, so Xcode Cloud can't see it")
        for scheme in schemes:
            check_scheme(scheme, defined_ids(framework_pbx))

    print(f"{passes} checks passed, {len(failures)} failed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
