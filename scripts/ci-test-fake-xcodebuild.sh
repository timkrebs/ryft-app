#!/bin/sh
# A stand-in for xcodebuild in `make lint` (CI_TEST_XCODEBUILD): the first start of each result bundle fails the way
# run 47016968544's unit-2 did, the second passes. Lets ci-test.sh's retry run without a simulator.
# FAKE_XCODEBUILD_DIR holds one marker per bundle that already failed once.
set -eu
bundle=
while [ "$#" -gt 0 ]; do
  if [ "$1" = -resultBundlePath ]; then bundle=$2; fi
  shift
done
marker="$FAKE_XCODEBUILD_DIR/$(basename "$bundle")"
if [ ! -e "$marker" ]; then
  : > "$marker"
  echo "Ryft encountered an error (Failed to install or launch the test runner. (Underlying Error: fake))"
  exit 65
fi
echo "** TEST EXECUTE SUCCEEDED **"
