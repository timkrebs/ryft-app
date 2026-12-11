#!/usr/bin/env python3
"""Tests for scripts/check-derived-data.py (make lint): python3 scripts/test_check_derived_data.py"""
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("check", os.path.join(HERE, "check-derived-data.py"))
check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check)

AUTH = check.AUTH_ENTRY

# scripts/check-release-auth-entry.sh's two calls as they were on main until 2026-12-11: each run left a new
# ~3.9 GB DerivedData folder behind.
AUTH_ENTRY_BEFORE = """\
setting() {
    if [ -n "${3:-}" ]; then
        xcodebuild -project "$work/Ryft.xcodeproj" -scheme Ryft -configuration "$1" -destination 'generic/platform=iOS' \\
            archive -showBuildSettings 2>/dev/null
    else
        xcodebuild -project "$work/Ryft.xcodeproj" -target Ryft -configuration "$1" -showBuildSettings 2>/dev/null
    fi | awk -v key="$2" '$1 == key && $2 == "=" { sub(/^[^=]*= ?/, ""); print; exit }'
}
"""

AUTH_ENTRY_AFTER = """\
setting() {
    if [ -n "${3:-}" ]; then
        xcodebuild -project "$work/Ryft.xcodeproj" -derivedDataPath "$work/DerivedData" \\
            -clonedSourcePackagesDirPath "$packages" -scheme Ryft -configuration "$1" archive -showBuildSettings
    else
        xcodebuild -project "$work/Ryft.xcodeproj" -derivedDataPath "$work/DerivedData" \\
            -clonedSourcePackagesDirPath "$packages" -scheme Ryft -configuration "$1" -showBuildSettings
    fi
}
"""


class CheckDerivedDataTests(unittest.TestCase):
    def test_the_auth_entry_check_as_it_was_fails_on_both_calls(self):
        errors = check.check(AUTH, AUTH_ENTRY_BEFORE)
        self.assertEqual(len(errors), 2, errors)
        self.assertTrue(all("without -derivedDataPath" in e for e in errors), errors)
        self.assertIn(f"{AUTH}:3:", errors[0])
        self.assertIn(f"{AUTH}:6:", errors[1])

    def test_the_auth_entry_check_with_its_derived_data_in_work_passes(self):
        self.assertEqual(check.check(AUTH, AUTH_ENTRY_AFTER), [])

    def test_the_auth_entry_check_with_derived_data_outside_work_fails(self):
        text = AUTH_ENTRY_AFTER.replace('"$work/DerivedData"', '"$HOME/DD"')
        errors = check.check(AUTH, text)
        self.assertEqual(len(errors), 2, errors)
        self.assertTrue(all('under "$work/"' in e for e in errors), errors)

    def test_target_with_derived_data_path_fails(self):
        text = 'xcodebuild -project "$work/Ryft.xcodeproj" -derivedDataPath "$work/DD" -target Ryft -showBuildSettings\n'
        errors = check.check(AUTH, text)
        self.assertEqual(len(errors), 1, errors)
        self.assertIn("-target", errors[0])

    def test_makefile_recipe_without_derived_data_path_fails(self):
        text = "test: config\n\txcodebuild -scheme Ryft -testPlan Unit -destination 'platform=iOS Simulator' test\n"
        errors = check.check("Makefile", text)
        self.assertEqual(len(errors), 1, errors)
        self.assertIn("Makefile:2:", errors[0])

    def test_makefile_recipe_with_env_and_continuations_passes(self):
        text = (
            "shots: config\n"
            "\tTEST_RUNNER_X=$(SHOTS) xcodebuild -scheme Ryft \\\n"
            "\t\t-derivedDataPath $(DERIVED) -only-testing:RyftTests/X test\n"
            "archive:\n"
            "\txcodebuild -scheme Ryft -configuration Release -derivedDataPath build/DerivedData archive\n"
        )
        self.assertEqual(check.check("Makefile", text), [])

    def test_makefile_path_outside_build_fails(self):
        text = "build:\n\txcodebuild -scheme Ryft -derivedDataPath /tmp/DD build\n"
        errors = check.check("Makefile", text)
        self.assertEqual(len(errors), 1, errors)
        self.assertIn("/tmp/DD", errors[0])

    def test_recipe_prefixes_paths_and_command_substitutions_are_calls(self):
        text = (
            "\t@xcodebuild -scheme Ryft build\n"
            "\t-xcodebuild -scheme Ryft build\n"
            "/usr/bin/xcodebuild -scheme Ryft build\n"
            'value="$(xcodebuild -project "$work/Ryft.xcodeproj" -scheme Ryft -showBuildSettings)"\n'
        )
        errors = check.check("scripts/x.sh", text)
        self.assertEqual([e.split(":")[1] for e in errors], ["1", "2", "3", "4"], errors)

    def test_export_archive_comments_and_quoted_text_are_not_calls(self):
        text = (
            "# `xcodebuild archive` in a comment\n"
            "\t# xcodebuild -scheme Ryft build, a recipe comment\n"
            'echo "  (xcodebuild -showBuildSettings failed; run it by hand)" >&2\n'
            "xcodebuild -exportArchive -archivePath build/Ryft.xcarchive -exportPath build/export \\\n"
            "    -exportOptionsPlist scripts/ExportOptions.plist\n"
            "xcodebuild -version\n"
            'set -- $xcodebuild test-without-building -xctestrun "$plan"\n'
            'for xcode in "$(command -v xcodebuild)"; do :; done\n'
        )
        self.assertEqual(check.calls(text)[0][0], 4)
        self.assertEqual(check.check("scripts/x.sh", text), [])

    def test_the_real_calls_are_found(self):
        # Guards against a check that passes because it sees nothing: the auth-entry script's two calls, and the
        # Makefile's build, test, archive, export and shot targets, and CI's builds.
        def found(path):
            with open(os.path.join(check.ROOT, path), encoding="utf-8") as f:
                return len(check.calls(f.read()))

        self.assertEqual(found(AUTH), 2)
        self.assertGreaterEqual(found("Makefile"), 9)
        self.assertGreaterEqual(found(".github/workflows/ios.yml"), 4)
        self.assertIn(".github/workflows/_testflight.yml", check.default_files())
        self.assertIn("scripts/contract/run.sh", check.default_files())

    def test_the_repository_passes(self):
        self.assertEqual(check.main([]), 0)


if __name__ == "__main__":
    unittest.main()
