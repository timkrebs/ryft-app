#!/bin/sh
# Install the owner's full-resolution originals. Validate all inputs before replacing any artwork.
set -eu
cd "$(dirname "$0")/.."
exports=docs/work/2026-12-12-direction-ui/figma/app-icon
previews=Ryft/Direction/Resources/DirectionAppIcons.xcassets
(cd "$exports" && shasum -a 256 -c SHA256SUMS)
for choice in default dark tinted; do
    png="$exports/$choice-1024.png"
    properties=$(sips -g format -g pixelWidth -g pixelHeight -g hasAlpha "$png")
    for required in 'format: png' 'pixelWidth: 1024' 'pixelHeight: 1024' 'hasAlpha: no'; do
        if ! echo "$properties" | grep -Fxq "  $required"; then
            echo "$png must have $required" >&2
            exit 1
        fi
    done
done

install_choice() {
    artwork="$exports/$1-1024.png"
    set_dir="Ryft/Assets.xcassets/$2.appiconset"
    cp "$artwork" "$set_dir/AppIcon-Light.png"
    cp "$artwork" "$set_dir/AppIcon-Dark.png"
    cp "$exports/tinted-1024.png" "$set_dir/AppIcon-Tinted.png"
    cp "$artwork" "$previews/DirectionIcon$3.imageset/preview.png"
}

install_choice default AppIcon Default
install_choice dark AppIconDark Dark
install_choice tinted AppIconTinted Tinted
