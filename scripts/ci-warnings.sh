#!/bin/sh
# Fails when an xcodebuild log has a warning in this repository's code (CLAUDE.md: zero warnings in our code).
# Usage: sh scripts/ci-warnings.sh <build.log>
# The one exception: Apple's StoreKitTest header (SKTestTransaction.h) uses SKPaymentTransactionState, deprecated in
# iOS 18. Config/Production.xcconfig reads that SDK module as a system header, so the warning shouldn't appear; if it
# does, it's Apple's, not ours, and only that file's deprecation passes.
set -eu
log=${1:?usage: ci-warnings.sh <build.log>}
[ -r "$log" ] || { echo "::error::ci-warnings: no log at $log"; exit 2; }

ours='^/.*/(Ryft|RyftTests|RyftUITests|RyftWidgets|Shared)/.*: warning:'
allowed='/StoreKitTest\.framework/Headers/SKTestTransaction\.h:[0-9]+:[0-9]+: warning: .*deprecated'
found=$(grep -E "$ours" "$log" | grep -vE "$allowed" || true)
if [ -n "$found" ]; then
  printf '%s\n' "$found" | while IFS= read -r line; do echo "::error::$line"; done
  echo "::error::$(printf '%s\n' "$found" | wc -l | tr -d ' ') warning(s) in our code (lines above)."
  exit 1
fi
echo "ci-warnings: no warnings in our code."
