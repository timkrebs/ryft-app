#!/usr/bin/env python3
"""Guards Ryft.entitlements (CLAUDE.md → signing).

Every key must have a matching capability in Signing & Capabilities. iOS refuses
to launch a build whose entitlements ask for more than the profile grants: an
empty `associated-domains` array once did exactly that ("inadequate
entitlements"). So this fails on:

- a key outside the allow-list below (add it through + Capability, then here),
- an empty array value, except `healthkit.access`, which Xcode's HealthKit
  capability writes as an empty array when clinical records are off,
- a pinned key (REQUIRED_VALUES) with another value, and
- a missing required key (REQUIRED_KEYS: Associated Domains, NFC).

The signed archive and IPA are checked against this file by
scripts/check-entitlements-signed.py.
"""
import plistlib
import sys

PATH = "Ryft/Ryft.entitlements"
PREFIX = "com.apple.developer."
ALLOWED = {
    "aps-environment",
    "com.apple.security.application-groups",
    PREFIX + "applesignin",
    # Universal links for the hydration stickers (/h/*); the AASA on ryftlab.de lists the app's paths.
    PREFIX + "associated-domains",
    # App Attest, `production` in every build (API.md → App Attest: the production servers accept no other).
    PREFIX + "devicecheck.appattest-environment",
    PREFIX + "healthkit",
    PREFIX + "healthkit.access",
    PREFIX + "healthkit.background-delivery",
    # NFC Tag Reading, for the sticker writer (#212).
    PREFIX + "nfc.readersession.formats",
}
EMPTY_ARRAY_OK = {PREFIX + "healthkit.access"}
# Keys whose value is fixed when present.
# - App Attest: the production servers accept production attestations only, and Xcode's + Capability writes
#   `development` (API.md → Conventions → App Attest → Environment).
# - Associated Domains: exactly the domain whose AASA lists the app's paths; any other domain (or a `?mode=developer`
#   suffix) makes universal links silently fall back to Safari.
# - NFC: exactly `TAG`, what the sticker writer (#212) was set up with in + Capability.
REQUIRED_VALUES = {
    PREFIX + "devicecheck.appattest-environment": "production",
    PREFIX + "associated-domains": ["applinks:ryftlab.de"],
    PREFIX + "nfc.readersession.formats": ["TAG"],
}
# Keys that must be there: without them the sticker links open Safari and the sticker writer can't start a session,
# and nothing else fails before a device test.
REQUIRED_KEYS = {PREFIX + "associated-domains", PREFIX + "nfc.readersession.formats"}


def check(entitlements) -> list:
    problems = []
    for key, value in entitlements.items():
        if key not in ALLOWED:
            problems.append(f"{key}: not in the allow-list (add capabilities through Signing & Capabilities → + Capability)")
        if isinstance(value, list) and not value and key not in EMPTY_ARRAY_OK:
            problems.append(f"{key}: empty array — the profile won't grant it; remove the key or add the capability")
        if key in REQUIRED_VALUES and value != REQUIRED_VALUES[key]:
            problems.append(f"{key}: {value!r}, must be {REQUIRED_VALUES[key]!r}")
    for key in sorted(REQUIRED_KEYS - set(entitlements)):
        problems.append(f"{key}: missing, must be {REQUIRED_VALUES[key]!r} (add it through + Capability)")
    return problems


def self_test() -> int:
    """The current file passes; wrong domains, a missing TAG and missing keys fail."""
    with open(PATH, "rb") as f:
        good = plistlib.load(f)
    assert check(good) == [], check(good)
    ad, nfc = PREFIX + "associated-domains", PREFIX + "nfc.readersession.formats"
    cases = [
        ({ad: ["applinks:ryftapp.de"]}, [f"{ad}: ['applinks:ryftapp.de'], must be ['applinks:ryftlab.de']"]),
        ({ad: ["applinks:ryftlab.de?mode=developer"]},
         [f"{ad}: ['applinks:ryftlab.de?mode=developer'], must be ['applinks:ryftlab.de']"]),
        ({nfc: ["NDEF"]}, [f"{nfc}: ['NDEF'], must be ['TAG']"]),
        ({nfc: []}, [f"{nfc}: empty array — the profile won't grant it; remove the key or add the capability",
                     f"{nfc}: [], must be ['TAG']"]),
        ({ad: None, nfc: None}, [f"{ad}: missing, must be ['applinks:ryftlab.de'] (add it through + Capability)",
                                 f"{nfc}: missing, must be ['TAG'] (add it through + Capability)"]),
        ({PREFIX + "nfc.readersession.iso7816.select-identifiers": ["A0"]},
         [f"{PREFIX}nfc.readersession.iso7816.select-identifiers: not in the allow-list "
          "(add capabilities through Signing & Capabilities → + Capability)"]),
    ]
    for changes, expected in cases:
        broken = {k: v for k, v in {**good, **changes}.items() if v is not None}
        got = check(broken)
        assert got == expected, f"{changes}: got {got}, want {expected}"
    print(f"check-entitlements: self-test ok ({len(cases)} cases)")
    return 0


def main() -> int:
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    with open(PATH, "rb") as f:
        entitlements = plistlib.load(f)
    problems = check(entitlements)
    for p in problems:
        print(f"{PATH}: {p}")
    if problems:
        print(f"\n{len(problems)} entitlement problem(s).")
        return 1
    print(f"Entitlements: {len(entitlements)} keys, all allowed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
