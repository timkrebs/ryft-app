#!/bin/sh
# Install the owner's full-resolution originals. Validate all inputs before replacing any artwork.
set -eu
cd "$(dirname "$0")/.."
exports=docs/brand/ryft/AppIcon.appiconset
previews=Ryft/Direction/Resources/DirectionAppIcons.xcassets
(cd "$exports" && shasum -a 256 -c SHA256SUMS)
for choice in Light Dark Tinted; do
    png="$exports/AppIcon-$choice.png"
    properties=$(sips -g format -g pixelWidth -g pixelHeight -g hasAlpha "$png")
    for required in 'format: png' 'pixelWidth: 1024' 'pixelHeight: 1024' 'hasAlpha: no'; do
        if ! echo "$properties" | grep -Fxq "  $required"; then
            echo "$png must have $required" >&2
            exit 1
        fi
    done
done

install_choice() {
    artwork="$exports/AppIcon-$1.png"
    set_dir="Ryft/Assets.xcassets/$2.appiconset"
    cp "$artwork" "$set_dir/AppIcon-Light.png"
    cp "$artwork" "$set_dir/AppIcon-Dark.png"
    cp "$exports/AppIcon-Tinted.png" "$set_dir/AppIcon-Tinted.png"
    cp "$artwork" "$previews/DirectionIcon$3.imageset/preview.png"
}

install_choice Light AppIcon Default
install_choice Dark AppIconDark Dark
install_choice Tinted AppIconTinted Tinted
