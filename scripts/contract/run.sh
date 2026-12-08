#!/bin/sh
# Contract check: the platform's API.md examples decode with the app's models.
#   scripts/contract/run.sh [path/to/API.md]   (default ../plattform/docs/API.md)
#   scripts/contract/run.sh --typecheck       (compile check only)
set -eu
api="${1:-../plattform/docs/API.md}"
set -- Ryft/Networking/Models.swift Ryft/Networking/Models+Status.swift Ryft/Networking/Models+Coach.swift \
  Ryft/Networking/Models+Hydration.swift \
  Ryft/Networking/DateParsing.swift Ryft/Networking/SleepMath.swift \
  Ryft/App/Formatting.swift Ryft/App/Rounding.swift scripts/contract/main.swift

if [ "$api" = --typecheck ]; then
  exec xcrun swiftc -swift-version 5 -typecheck "$@"
fi

out="${TMPDIR:-/tmp}/ryft-contract"
rm -rf "$out" && mkdir -p "$out"
python3 scripts/contract/extract.py "$api" "$out/examples"
xcrun swiftc -swift-version 5 -O -o "$out/contract" "$@"
"$out/contract" "$out/examples"
