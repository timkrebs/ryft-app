#!/bin/sh
# Export this run to a fresh directory, so an older attachment cannot mask a missing one.
set -eu
[ "$#" -eq 1 ] || { echo "usage: $0 RUN.xcresult" >&2; exit 2; }
case $1 in /*) bundle=$1 ;; *) bundle="$PWD/$1" ;; esac
cd "$(dirname "$0")/.."
base=docs/work/2026-12-12-direction-ui/figma
out=build/direction-shots/components
mkdir -p build/scratch "$out"
work=$(mktemp -d "$PWD/build/scratch/direction-components.XXXXXX")
trap 'rm -rf "$work"' EXIT
export TMPDIR="$work"
sh scripts/export-ui-shots.sh "$work/images" "$bundle"

# The index supplies every slug, including masters whose reference has yet to arrive.
awk -F ' *\\| *' '/^[|] [a-z][a-z-]+ [|]/ {print $2}' "$base/components.md" > "$work/slugs"
[ "$(wc -l < "$work/slugs")" -eq 31 ] || { echo "Incomplete component index" >&2; exit 2; }
# A partial comparison must not leave the previous run's verdict in place.
rm -f "$out/summary.txt"
failed=0
while IFS= read -r slug; do
    name="component-$slug.png"
    # Replace this slug's artifacts as a group only after comparison has finished.
    mkdir "$work/$slug"
    if [ ! -s "$work/images/$name" ]; then
        status="FAIL (missing attachment)"
        failed=1
    elif [ ! -s "$base/components/$slug.png" ]; then
        status="no reference"
    elif python3 scripts/direction-compare.py --component "$work/images/$name" "$base/components/$slug.png" \
        --out "$work/$slug" > "$work/$slug/comparison.log" 2>&1; then
        status=PASS
    else
        status=$(tail -1 "$work/$slug/comparison.log")
        case $status in FAIL:*) ;; *) status="FAIL (comparison error)" ;; esac
        failed=1
    fi
    if [ -f "$work/images/$name" ]; then
        mv -f "$work/images/$name" "$out/$name"
    else
        rm -f "$out/$name"
    fi
    rm -rf "$out/$slug"
    mv "$work/$slug" "$out/$slug"
    echo "$slug $status" >> "$work/summary.txt"
done < "$work/slugs"
mv -f "$work/summary.txt" "$out/summary.txt"
cat "$out/summary.txt"
exit "$failed"
