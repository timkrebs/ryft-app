#!/usr/bin/env python3
"""Check Ryft's embedded app extensions and the notification service's signing settings."""
import re
import sys
from pathlib import Path

PATH = Path("Ryft.xcodeproj/project.pbxproj")
SERVICE = "RyftNotificationService"
BUNDLE_ID = "dev.timkrebs.ryft.NotificationService"
ENTITLEMENTS = f"{SERVICE}/{SERVICE}.entitlements"
EXTENSIONS = ("RyftWidgetsExtension.appex", f"{SERVICE}.appex")
OBJECT_ID = r"[0-9A-Fa-f]{24}"


def objects(project):
    """Read the top-level object definitions in Xcode's text format, ignoring labels in comments."""
    project = re.sub(r"/\*.*?\*/", "", project, flags=re.S)
    # Xcode writes some definitions on one line and indents the closing brace of the others.
    pattern = rf"^\t\t({OBJECT_ID})[ \t]*= \{{([^\n]*\}};[ \t]*$|\n.*?^\t\t\}};)"
    return dict(re.findall(pattern, project, flags=re.M | re.S))


def setting(block, key):
    match = re.search(rf"\b{re.escape(key)}\s*=\s*(?:\"([^\"]*)\"|([^;\s]+))\s*(?:/\*[^\n]*?\*/\s*)?;", block)
    if match:
        return match[1] if match[1] is not None else match[2]
    return None


def references(block, key):
    match = re.search(rf"\b{re.escape(key)}\s*=\s*\(([^)]*)\);", block)
    return re.findall(OBJECT_ID, match[1]) if match else []


def targets(project, definitions):
    root = setting(project, "rootObject")
    project_targets = (definitions.get(ref, "") for ref in references(definitions.get(root, ""), "targets"))
    return {setting(target, "name"): target for target in project_targets
            if setting(target, "isa") == "PBXNativeTarget"}


def embedded_files(app, definitions):
    phases = [definitions.get(ref, "") for ref in references(app, "buildPhases")]
    embed_phases = [phase for phase in phases if setting(phase, "isa") == "PBXCopyFilesBuildPhase"
                    and setting(phase, "name") == "Embed Foundation Extensions"]
    if len(embed_phases) != 1 or setting(embed_phases[0], "dstSubfolderSpec") != "13":
        return {}
    files = {}
    for ref in references(embed_phases[0], "files"):
        build_file = definitions.get(ref, "")
        product = definitions.get(setting(build_file, "fileRef"), "")
        if setting(build_file, "isa") == "PBXBuildFile" and setting(product, "isa") == "PBXFileReference":
            files[setting(product, "path")] = ref
    return files


def check(project):
    definitions = objects(project)
    native_targets = targets(project, definitions)
    files = embedded_files(native_targets.get("Ryft", ""), definitions)
    problems = [f"Ryft's Embed Foundation Extensions phase must copy {name} into PlugIns."
                for name in EXTENSIONS if name not in files]

    extension = native_targets.get(SERVICE, "")
    config_list = definitions.get(setting(extension, "buildConfigurationList"), "")
    configurations = references(config_list, "buildConfigurations")
    if not configurations:
        return problems + [f"{SERVICE} must have a target with build configurations."]
    for ref in configurations:
        config = definitions.get(ref, "")
        name = setting(config, "name") or ref
        for key, expected in (("PRODUCT_BUNDLE_IDENTIFIER", BUNDLE_ID), ("CODE_SIGN_ENTITLEMENTS", ENTITLEMENTS)):
            actual = setting(config, key)
            if actual != expected:
                problems.append(f"{SERVICE} {name} must set {key} to {expected} (found {actual!r}).")
    return problems


def self_test(project):
    assert check(project) == [], check(project)
    definitions = objects(project)
    app = targets(project, definitions)["Ryft"]
    service_build_file = embedded_files(app, definitions)[f"{SERVICE}.appex"]
    missing, count = re.subn(rf"^[ \t]*{service_build_file}\b[^\n]*,[ \t]*\n", "", project, count=1, flags=re.M)
    assert count == 1
    wrong_id = re.sub(rf'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*"?{re.escape(BUNDLE_ID)}"?\s*;',
                      "PRODUCT_BUNDLE_IDENTIFIER = dev.timkrebs.ryft.WrongService;", project, count=1)
    wrong_entitlements = re.sub(rf'CODE_SIGN_ENTITLEMENTS\s*=\s*"?{re.escape(ENTITLEMENTS)}"?\s*;',
                                "CODE_SIGN_ENTITLEMENTS = RyftWidgetsExtension.entitlements;", project, count=1)
    cases = (
        (missing, f"Embed Foundation Extensions phase must copy {SERVICE}.appex"),
        (wrong_id, f"must set PRODUCT_BUNDLE_IDENTIFIER to {BUNDLE_ID}"),
        (wrong_entitlements, f"must set CODE_SIGN_ENTITLEMENTS to {ENTITLEMENTS}"),
    )
    for broken, expected in cases:
        problems = check(broken)
        assert any(expected in problem for problem in problems), problems
    print(f"check-embedded-extensions: self-test ok ({len(cases)} cases)")


def main() -> int:
    project = PATH.read_text(encoding="utf-8")
    if sys.argv[1:] == ["--self-test"]:
        self_test(project)
        return 0
    problems = check(project)
    for problem in problems:
        print(f"{PATH}: {problem}", file=sys.stderr)
    if problems:
        return 1
    print("Embedded extensions: widget and notification service, with notification service signing settings.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
