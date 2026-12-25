#!/usr/bin/env python3
"""Prints and checks the entitlements in the code signatures of Ryft.app, its widget and its notification service.

  python3 scripts/check-entitlements-signed.py archive <path to Ryft.app>   # after scripts/adhoc-sign-archive.sh
  python3 scripts/check-entitlements-signed.py export  <path to Ryft.app>   # the app unpacked from the exported IPA
  python3 scripts/check-entitlements-signed.py --self-test                  # make lint

All three bundles must be there, found by bundle ID (CFBundleIdentifier), not by file name: the app, the widget and
the notification service (BUNDLES). Any other bundle in PlugIns/ fails too.

`archive`: every key of the target's entitlements file (CODE_SIGN_ENTITLEMENTS) is signed with the same value.

`export` (distribution signing): the signed entitlements are exactly the expected distribution values:
- every key of the entitlements file with its value (App Group, HealthKit, Sign in with Apple, App Attest, and
  Associated Domains or NFC formats once the file has them), except aps-environment, which must be `production`;
- application-identifier = <team>.<bundle ID>, com.apple.developer.team-identifier = <team>, the team being the
  `teamID` of scripts/ExportOptions.plist;
- no get-task-allow (or false);
- nothing else, apart from what a distribution profile adds on its own (PROFILE_EXTRAS). So an Associated Domains or
  NFC key that isn't in the file fails as well.
- the embedded provisioning profile names the same application-identifier and team.

Exit 1 on any gap, so a TestFlight run stops before the upload instead of sending an IPA whose widget can't read
the App Group (the widget's data, the notification service's recipient and Demo state) or that App Store Connect
rejects. Used by .github/workflows/_testflight.yml for the dry run and for the
IPA it uploads. Tests: scripts/test_check_entitlements_signed.py (fixtures in scripts/fixtures/entitlements-signed/).
"""
import os
import plistlib
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP_ID = "dev.timkrebs.ryft"
WIDGET_ID = "dev.timkrebs.ryft.RyftWidgets"
NOTIFICATION_SERVICE_ID = "dev.timkrebs.ryft.NotificationService"
# Bundle ID → its target's entitlements file (relative to the repo root).
BUNDLES = {
    APP_ID: "Ryft/Ryft.entitlements",
    WIDGET_ID: "RyftWidgetsExtension.entitlements",
    # The App Group lets PushRecipient.sharedDefaults read the account and Demo state the app writes.
    NOTIFICATION_SERVICE_ID: "RyftNotificationService/RyftNotificationService.entitlements",
}
EXPORT_OPTIONS = "scripts/ExportOptions.plist"
# Keys an App Store distribution profile adds by itself; checked for their value, not required.
PROFILE_EXTRAS = ("keychain-access-groups", "beta-reports-active", "get-task-allow")


def load_plist(path):
    with open(os.path.join(ROOT, path), "rb") as f:
        return plistlib.load(f)


def wanted_entitlements(bundle_id):
    return load_plist(BUNDLES[bundle_id])


def team_id():
    return load_plist(EXPORT_OPTIONS)["teamID"]


def expected_distribution(bundle_id, wanted, team):
    """The signed entitlements an App Store export must carry for `bundle_id`."""
    expected = dict(wanted)
    if "aps-environment" in expected:
        expected["aps-environment"] = "production"
    expected["application-identifier"] = f"{team}.{bundle_id}"
    expected["com.apple.developer.team-identifier"] = team
    return expected


def gaps(stage, bundle_id, wanted, got, team=None, profile=None):
    """The problems with one bundle's signed entitlements `got`, given its entitlements file `wanted`."""
    if stage == "archive":
        errors = [f"{bundle_id}: missing {key}" for key in sorted(wanted) if key not in got]
        errors += [f"{bundle_id}: {key} is {got[key]!r}, want {wanted[key]!r}"
                   for key in sorted(wanted) if key in got and got[key] != wanted[key]]
        return errors
    expected = expected_distribution(bundle_id, wanted, team)
    errors = []
    for key in sorted(expected):
        if key not in got:
            errors.append(f"{bundle_id}: missing {key}")
        elif got[key] != expected[key]:
            errors.append(f"{bundle_id}: {key} is {got[key]!r}, want {expected[key]!r}")
    for key in sorted(set(got) - set(expected)):
        value = got[key]
        if key == "get-task-allow":
            if value is not False:
                errors.append(f"{bundle_id}: get-task-allow is {value!r}, not a distribution signature")
        elif key == "beta-reports-active":
            if value is not True:
                errors.append(f"{bundle_id}: beta-reports-active is {value!r}, want True")
        elif key == "keychain-access-groups":
            if not isinstance(value, list) or not all(str(g).startswith(f"{team}.") for g in value):
                errors.append(f"{bundle_id}: keychain-access-groups {value!r} outside team {team}")
        else:
            errors.append(f"{bundle_id}: unexpected {key} = {value!r} (not in {BUNDLES[bundle_id]})")
    if profile is not None:
        profile_ents = profile.get("Entitlements", {})
        if profile_ents.get("application-identifier") != expected["application-identifier"]:
            errors.append(f"{bundle_id}: provisioning profile is for "
                          f"{profile_ents.get('application-identifier')!r}, want {expected['application-identifier']!r}")
        if team not in profile.get("TeamIdentifier", []):
            errors.append(f"{bundle_id}: provisioning profile team {profile.get('TeamIdentifier')!r}, want {team!r}")
    return errors


def check_bundles(stage, found, team=None, profiles=None):
    """`found`: bundle ID → signed entitlements, for every bundle in the app. All errors, every bundle in BUNDLES required."""
    errors = [f"missing bundle {bid}" for bid in BUNDLES if bid not in found]
    errors += [f"{bid}: unknown bundle; add it to BUNDLES in scripts/check-entitlements-signed.py"
               for bid in sorted(found) if bid not in BUNDLES]
    for bid in sorted(b for b in found if b in BUNDLES):
        profile = (profiles or {}).get(bid) if stage == "export" else None
        if stage == "export" and profiles is not None and profile is None:
            errors.append(f"{bid}: no embedded.mobileprovision")
        errors += gaps(stage, bid, wanted_entitlements(bid), found[bid], team, profile)
    return errors


def bundle_paths(app):
    paths = [app]
    plugins = os.path.join(app, "PlugIns")
    if os.path.isdir(plugins):
        paths += sorted(os.path.join(plugins, p) for p in os.listdir(plugins) if p.endswith(".appex"))
    return paths


def bundle_id(path):
    with open(os.path.join(path, "Info.plist"), "rb") as f:
        return plistlib.load(f).get("CFBundleIdentifier", "")


def signed_entitlements(bundle):
    out = subprocess.run(
        ["codesign", "-d", "--entitlements", "-", "--xml", bundle],
        check=True, capture_output=True,
    ).stdout
    return plistlib.loads(out) if out.strip() else {}


def embedded_profile(bundle):
    path = os.path.join(bundle, "embedded.mobileprovision")
    if not os.path.exists(path):
        return None
    out = subprocess.run(["security", "cms", "-D", "-i", path], check=True, capture_output=True).stdout
    return plistlib.loads(out)


def collect(stage, app):
    found, profiles = {}, {}
    for path in bundle_paths(app):
        bid = bundle_id(path)
        if bid in found:
            sys.exit(f"::error::Entitlements: two bundles with ID {bid}")
        found[bid] = signed_entitlements(path)
        print(f"== {bid} ({os.path.basename(path)}, {stage}), {len(found[bid])} entitlements")
        for key in sorted(found[bid]):
            print(f"   {key} = {found[bid][key]!r}")
        if stage == "export":
            profile = embedded_profile(path)
            if profile is not None:
                profiles[bid] = profile
    return found, profiles


def self_test():
    for path in list(BUNDLES.values()) + [EXPORT_OPTIONS]:
        load_plist(path)
    team = team_id()
    assert len(team) == 10, team
    app = wanted_entitlements(APP_ID)
    exported = expected_distribution(APP_ID, app, team)
    assert gaps("archive", APP_ID, app, dict(app)) == []
    assert gaps("export", APP_ID, app, exported, team) == []
    print("check-entitlements-signed: self-test ok (cases: scripts/test_check_entitlements_signed.py)")


def main():
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    if len(sys.argv) != 3 or sys.argv[1] not in ("archive", "export"):
        sys.exit(__doc__)
    stage, app = sys.argv[1], sys.argv[2].rstrip("/")
    found, profiles = collect(stage, app)
    team = team_id() if stage == "export" else None
    errors = check_bundles(stage, found, team, profiles if stage == "export" else None)
    for e in errors:
        print(f"::error::Entitlements: {e}")
    if errors:
        sys.exit(1)
    print(f"Entitlements as expected in {len(found)} bundles ({stage}" + (f", team {team})." if team else ")."))


if __name__ == "__main__":
    main()
