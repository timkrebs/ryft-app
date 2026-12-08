#!/usr/bin/env python3
"""Prints and checks the entitlements in the code signatures of Ryft.app and its extensions.

  python3 scripts/check-entitlements-signed.py archive <path to Ryft.app>   # after scripts/adhoc-sign-archive.sh
  python3 scripts/check-entitlements-signed.py export  <path to Ryft.app>   # the app unpacked from the exported IPA
  python3 scripts/check-entitlements-signed.py --self-test                  # make lint

Every key in the target's entitlements file (CODE_SIGN_ENTITLEMENTS) must be in the signature. `archive` also wants the
same values. `export` (distribution signing) also wants application-identifier and the team identifier from the
profile, aps-environment `production`, and no get-task-allow. Exit 1 on any gap, so a dry run fails instead of
reporting a signed IPA that is missing HealthKit or the App Group. Used by .github/workflows/_testflight.yml.
"""
import os
import plistlib
import subprocess
import sys

SOURCES = {
    "Ryft.app": "Ryft/Ryft.entitlements",
    "RyftWidgetsExtension.appex": "RyftWidgetsExtension.entitlements",
}
PROFILE_KEYS = ("application-identifier", "com.apple.developer.team-identifier")


def gaps(stage, name, wanted, got):
    """The problems with one bundle's signed entitlements `got`, given its entitlements file `wanted`."""
    errors = [f"{name}: missing {key}" for key in sorted(wanted) if key not in got]
    if stage == "archive":
        errors += [f"{name}: {key} is {got[key]!r}, want {wanted[key]!r}"
                   for key in sorted(wanted) if key in got and got[key] != wanted[key]]
        return errors
    errors += [f"{name}: missing {key} (distribution profile)" for key in PROFILE_KEYS if key not in got]
    if got.get("get-task-allow"):
        errors.append(f"{name}: get-task-allow is set, not a distribution signature")
    if "aps-environment" in wanted and got.get("aps-environment") != "production":
        errors.append(f"{name}: aps-environment is {got.get('aps-environment')!r}, want 'production'")
    return errors


def signed_entitlements(bundle):
    out = subprocess.run(
        ["codesign", "-d", "--entitlements", "-", "--xml", bundle],
        check=True, capture_output=True,
    ).stdout
    return plistlib.loads(out) if out.strip() else {}


def check(stage, bundle):
    name = os.path.basename(bundle)
    if name not in SOURCES:
        return [f"{name}: no entitlements file known; add it to SOURCES in scripts/check-entitlements-signed.py"]
    with open(SOURCES[name], "rb") as f:
        wanted = plistlib.load(f)
    got = signed_entitlements(bundle)
    print(f"== {name} ({stage}), {len(got)} entitlements")
    for key in sorted(got):
        print(f"   {key} = {got[key]!r}")
    return gaps(stage, name, wanted, got)


def self_test():
    for path in SOURCES.values():
        with open(path, "rb") as f:
            plistlib.load(f)
    wanted = {"aps-environment": "development", "com.apple.developer.healthkit": True,
              "com.apple.developer.healthkit.access": [],
              "com.apple.security.application-groups": ["group.dev.timkrebs.ryft"]}
    assert gaps("archive", "Ryft.app", wanted, dict(wanted)) == []
    assert gaps("archive", "Ryft.app", wanted, {}) == [f"Ryft.app: missing {k}" for k in sorted(wanted)]
    assert len(gaps("archive", "Ryft.app", wanted, {**wanted, "aps-environment": "production"})) == 1
    exported = {**wanted, "aps-environment": "production", "get-task-allow": False,
                "application-identifier": "M77SKHKG63.dev.timkrebs.ryft",
                "com.apple.developer.team-identifier": "M77SKHKG63"}
    assert gaps("export", "Ryft.app", wanted, exported) == []
    assert gaps("export", "Ryft.app", wanted, {**exported, "aps-environment": "development"}) == [
        "Ryft.app: aps-environment is 'development', want 'production'"]
    assert gaps("export", "Ryft.app", wanted, {**exported, "get-task-allow": True}) == [
        "Ryft.app: get-task-allow is set, not a distribution signature"]
    stripped = {k: v for k, v in exported.items() if k != "com.apple.security.application-groups"}
    assert gaps("export", "Ryft.app", wanted, stripped) == [
        "Ryft.app: missing com.apple.security.application-groups"]
    widgets = {"com.apple.security.application-groups": ["group.dev.timkrebs.ryft"]}
    assert gaps("export", "RyftWidgetsExtension.appex", widgets, widgets) == [
        f"RyftWidgetsExtension.appex: missing {k} (distribution profile)" for k in PROFILE_KEYS]
    print("check-entitlements-signed: self-test ok")


def main():
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    if len(sys.argv) != 3 or sys.argv[1] not in ("archive", "export"):
        sys.exit(__doc__)
    stage, app = sys.argv[1], sys.argv[2].rstrip("/")
    bundles = [app]
    plugins = os.path.join(app, "PlugIns")
    if os.path.isdir(plugins):
        bundles += sorted(os.path.join(plugins, p) for p in os.listdir(plugins) if p.endswith(".appex"))
    errors = [e for b in bundles for e in check(stage, b)]
    for e in errors:
        print(f"::error::Entitlements: {e}")
    if errors:
        sys.exit(1)
    print(f"Entitlements complete in {len(bundles)} bundles ({stage}).")


if __name__ == "__main__":
    main()
