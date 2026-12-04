#!/bin/sh
# Prints the Developer directory of the Xcode pinned in .xcode-version, for DEVELOPER_DIR.
# GitHub's images install it as /Applications/Xcode_<version>.app; a self-hosted Mac usually
# has /Applications/Xcode.app. Any /Applications/Xcode*.app whose version matches will do.
# No sudo: the caller exports DEVELOPER_DIR instead of running xcode-select, so a
# self-hosted runner never waits for a password and the machine's own selection stays.
#
# XCODE_FALLBACK_MAJOR (GitHub's free `macos-26` runner, MAC_POOL=free; docs/CI.md → Free runner): when the pinned
# Xcode isn't installed, the newest installed Xcode of that major version instead (26 → Xcode 26.6 today). The pin
# still wins wherever it is installed, so the day GitHub adds Xcode 27.2 to the image, the job uses it. Which one was
# chosen, and why, goes to stderr (the job log).
set -eu
want="$(tr -d '[:space:]' < .xcode-version)"
version_of() {
  /usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$1/Contents/version.plist" 2>/dev/null || true
}
for app in "/Applications/Xcode_${want}.app" /Applications/Xcode*.app; do
  [ -d "$app" ] || continue
  if [ "$(version_of "$app")" = "$want" ]; then
    echo "select-xcode: $app ($want, the pin in .xcode-version)" >&2
    echo "$app/Contents/Developer"
    exit 0
  fi
done
if [ -n "${XCODE_FALLBACK_MAJOR:-}" ]; then
  best= best_version=
  for app in /Applications/Xcode*.app; do
    [ -d "$app" ] || continue
    # Never a beta or release candidate: their version strings look like releases, and their simulators may be missing.
    case "$app" in *[Bb]eta*|*Release_Candidate*|*_RC*) continue ;; esac
    have="$(version_of "$app")"
    case "$have" in "$XCODE_FALLBACK_MAJOR"|"$XCODE_FALLBACK_MAJOR".*) ;; *) continue ;; esac
    if [ -z "$best" ] || [ "$(printf '%s\n%s\n' "$best_version" "$have" | sort -V | tail -n 1)" = "$have" ]; then
      [ "$have" = "$best_version" ] && continue
      best=$app best_version=$have
    fi
  done
  if [ -n "$best" ]; then
    echo "select-xcode: installed on this runner:" >&2
    for app in /Applications/Xcode*.app; do
      [ -d "$app" ] && echo "  $app: $(version_of "$app")" >&2
    done
    echo "select-xcode: $best ($best_version): Xcode $want (.xcode-version) isn't on this runner; the newest Xcode $XCODE_FALLBACK_MAJOR instead (XCODE_FALLBACK_MAJOR)" >&2
    echo "$best/Contents/Developer"
    exit 0
  fi
fi
echo "Xcode $want (.xcode-version) is not on this runner. Installed:" >&2
for app in /Applications/Xcode*.app; do
  [ -d "$app" ] && echo "  $app: $(version_of "$app")" >&2
done
exit 1
