#!/usr/bin/env python3
"""Tests for scripts/check-entitlements-signed.py (make lint): python3 scripts/test_check_entitlements_signed.py

The cases live in scripts/fixtures/entitlements-signed/: export-ok.json is a good App Store export of the app, the
widget and the notification service (signed entitlements by bundle ID), cases.json the broken variants and the errors each must produce. If an
entitlements file gains a capability, add it to export-ok.json.
"""
import copy
import importlib.util
import json
import os
import plistlib
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
FIXTURES = os.path.join(HERE, "fixtures", "entitlements-signed")
spec = importlib.util.spec_from_file_location("check", os.path.join(HERE, "check-entitlements-signed.py"))
check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check)

TEAM = "M77SKHKG63"


def fixture(name):
    with open(os.path.join(FIXTURES, name)) as f:
        return json.load(f)


def profile(bundle_id, team=TEAM):
    return {"TeamIdentifier": [team], "Entitlements": {"application-identifier": f"{team}.{bundle_id}"}}


def profiles():
    return {bid: profile(bid) for bid in check.BUNDLES}


def apply_case(base, case):
    found = copy.deepcopy(base)
    for bid, changes in case.get("set", {}).items():
        for key, value in changes.items():
            if value is None:
                found[bid].pop(key, None)
            else:
                found[bid][key] = value
    for bid in case.get("drop", []):
        found.pop(bid)
    return found


class ExportTests(unittest.TestCase):
    def test_team_comes_from_export_options(self):
        self.assertEqual(check.team_id(), TEAM)

    def test_good_export_passes(self):
        self.assertEqual(check.check_bundles("export", fixture("export-ok.json"), TEAM, profiles()), [])

    def test_fixture_cases(self):
        base = fixture("export-ok.json")
        for case in fixture("cases.json")["cases"]:
            with self.subTest(case["name"]):
                found = apply_case(base, case)
                got = check.check_bundles("export", found, TEAM, {b: p for b, p in profiles().items() if b in found})
                self.assertEqual(got, case["expect"])

    def test_unknown_extension_fails(self):
        found = {**fixture("export-ok.json"), "dev.timkrebs.ryft.Other": {}}
        self.assertEqual(check.check_bundles("export", found, TEAM, profiles()),
                         ["dev.timkrebs.ryft.Other: unknown bundle; add it to BUNDLES in scripts/check-entitlements-signed.py"])

    def test_profile_for_another_app_or_team_fails(self):
        p = profiles()
        p[check.WIDGET_ID] = profile(check.APP_ID)
        p[check.APP_ID] = profile(check.APP_ID, team="AAAAAAAAAA")
        self.assertEqual(check.check_bundles("export", fixture("export-ok.json"), TEAM, p), [
            "dev.timkrebs.ryft: provisioning profile is for 'AAAAAAAAAA.dev.timkrebs.ryft', want 'M77SKHKG63.dev.timkrebs.ryft'",
            "dev.timkrebs.ryft: provisioning profile team ['AAAAAAAAAA'], want 'M77SKHKG63'",
            "dev.timkrebs.ryft.RyftWidgets: provisioning profile is for 'M77SKHKG63.dev.timkrebs.ryft', want 'M77SKHKG63.dev.timkrebs.ryft.RyftWidgets'",
        ])

    def test_missing_profile_fails(self):
        p = profiles()
        del p[check.WIDGET_ID]
        self.assertEqual(check.check_bundles("export", fixture("export-ok.json"), TEAM, p),
                         ["dev.timkrebs.ryft.RyftWidgets: no embedded.mobileprovision"])

    def test_associated_domains_and_nfc_compare_values_once_in_the_file(self):
        wanted = {"com.apple.developer.associated-domains": ["applinks:ryftlab.de"],
                  "com.apple.developer.nfc.readersession.formats": ["TAG"]}
        good = check.expected_distribution(check.APP_ID, wanted, TEAM)
        self.assertEqual(check.gaps("export", check.APP_ID, wanted, good, TEAM), [])
        bad = {**good, "com.apple.developer.associated-domains": [],
               "com.apple.developer.nfc.readersession.formats": ["NDEF"]}
        self.assertEqual(check.gaps("export", check.APP_ID, wanted, bad, TEAM), [
            "dev.timkrebs.ryft: com.apple.developer.associated-domains is [], want ['applinks:ryftlab.de']",
            "dev.timkrebs.ryft: com.apple.developer.nfc.readersession.formats is ['NDEF'], want ['TAG']",
        ])


class ArchiveTests(unittest.TestCase):
    def test_archive_wants_file_values(self):
        found = {bid: check.wanted_entitlements(bid) for bid in check.BUNDLES}
        app = found[check.APP_ID]
        self.assertEqual(check.check_bundles("archive", found), [])
        self.assertEqual(check.check_bundles("archive", {check.APP_ID: {**app, "aps-environment": "production"}}), [
            "missing bundle dev.timkrebs.ryft.RyftWidgets",
            "missing bundle dev.timkrebs.ryft.NotificationService",
            "dev.timkrebs.ryft: aps-environment is 'production', want 'development'",
        ])

    def test_archive_needs_associated_domains_and_nfc(self):
        found = {bid: check.wanted_entitlements(bid) for bid in check.BUNDLES}
        app = found[check.APP_ID]
        self.assertEqual(app["com.apple.developer.associated-domains"], ["applinks:ryftlab.de"])
        self.assertEqual(app["com.apple.developer.nfc.readersession.formats"], ["TAG"])
        signed = {k: v for k, v in app.items() if k != "com.apple.developer.associated-domains"}
        signed["com.apple.developer.nfc.readersession.formats"] = ["NDEF"]
        self.assertEqual(check.check_bundles("archive", {**found, check.APP_ID: signed}), [
            "dev.timkrebs.ryft: missing com.apple.developer.associated-domains",
            "dev.timkrebs.ryft: com.apple.developer.nfc.readersession.formats is ['NDEF'], want ['TAG']",
        ])


class BundleDiscoveryTests(unittest.TestCase):
    """The bundles are found by CFBundleIdentifier on disk, so an app without PlugIns/ fails."""

    def make_app(self, root, extensions):
        app = os.path.join(root, "Payload", "Ryft.app")
        os.makedirs(app)
        with open(os.path.join(app, "Info.plist"), "wb") as f:
            plistlib.dump({"CFBundleIdentifier": check.APP_ID}, f, fmt=plistlib.FMT_BINARY)
        for index, bundle_id in enumerate(extensions):
            appex = os.path.join(app, "PlugIns", f"Renamed{index}.appex")
            os.makedirs(appex)
            with open(os.path.join(appex, "Info.plist"), "wb") as f:
                plistlib.dump({"CFBundleIdentifier": bundle_id}, f, fmt=plistlib.FMT_BINARY)
        return app

    def run_collect(self, app):
        signed = fixture("export-ok.json")

        def entitlements(path):
            return signed[check.bundle_id(path)]

        def embedded(path):
            return profile(check.bundle_id(path))

        with mock.patch.object(check, "signed_entitlements", entitlements), \
             mock.patch.object(check, "embedded_profile", embedded), \
             mock.patch("builtins.print"):
            found, profs = check.collect("export", app)
        return check.check_bundles("export", found, TEAM, profs)

    def test_app_with_both_extensions_passes(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(
                self.run_collect(self.make_app(root, [check.WIDGET_ID, check.NOTIFICATION_SERVICE_ID])), []
            )

    def test_app_without_the_notification_service_fails(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(self.run_collect(self.make_app(root, [check.WIDGET_ID])),
                             ["missing bundle dev.timkrebs.ryft.NotificationService"])

    def test_app_without_plugins_fails(self):
        with tempfile.TemporaryDirectory() as root:
            self.assertEqual(self.run_collect(self.make_app(root, [])), [
                "missing bundle dev.timkrebs.ryft.RyftWidgets",
                "missing bundle dev.timkrebs.ryft.NotificationService",
            ])


if __name__ == "__main__":
    unittest.main(verbosity=1)
