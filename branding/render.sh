#!/usr/bin/env bash
# Renders the SVGs in branding/ into the PNGs the OS ships.
# Needs rsvg-convert (librsvg) and python3. Run from anywhere:
#   branding/render.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(dirname "$here")
out="$root/system_files/shared"
cd "$here"
python3 generate.py

svg() { rsvg-convert "$@"; }


# Wallpapers (3840x2160) and small previews for the KDE wallpaper picker
mkdir -p "$out/usr/share/backgrounds/rex"
for name in ember paper night; do
    svg -w 3840 -h 2160 "wallpapers/rex-$name.svg" -o "$out/usr/share/backgrounds/rex/rex-$name.png"
    pkg="$out/usr/share/wallpapers/Rex${name^}"
    mkdir -p "$pkg/contents/images"
    svg -w 3840 -h 2160 "wallpapers/rex-$name.svg" -o "$pkg/contents/images/3840x2160.png"
    svg -w 400 -h 225 "wallpapers/rex-$name.svg" -o "$pkg/contents/screenshot.png"
    cat > "$pkg/metadata.json" <<JSON
{
    "KPlugin": {
        "Authors": [{ "Name": "RexSystems" }],
        "Id": "Rex${name^}",
        "License": "CC-BY-SA-4.0",
        "Name": "Rex ${name^}"
    }
}
JSON
done

# Icons
ic="$out/usr/share/icons/hicolor"
mkdir -p "$ic/scalable/apps" "$ic/scalable/places"
cp rex-linux-icon.svg "$ic/scalable/apps/rex-linux-logo.svg"
cp rex-linux-glyph.svg "$ic/scalable/apps/start-here.svg"
for n in distributor-logo start-here bazzite-logo bazzite-logo-le; do
    cp rex-linux-glyph.svg "$ic/scalable/places/$n.svg"
done
for n in distributor-logo-white bazzite-logo-white; do
    cp rex-linux-glyph-white.svg "$ic/scalable/places/$n.svg"
done
for s in 16 22 24 32 36 48 64 96 128 256 512; do
    mkdir -p "$ic/${s}x${s}/apps"
    svg -w "$s" -h "$s" rex-linux-icon.svg -o "$ic/${s}x${s}/apps/rex-linux-logo.png"
done
# Bazzite keeps these PNGs directly in the size folder; replace them in place.
for s in 16 22 24 32 36 48 96 256; do
    svg -w "$s" -h "$s" rex-linux-icon.svg -o "$ic/${s}x${s}/bazzite-logo-icon.png"
done

# Pixmaps used by the login screen, About pages and installers
px="$out/usr/share/pixmaps"
mkdir -p "$px"
svg -h 164 rex-linux-wordmark-light.svg -o "$px/fedora-logo.png"
svg -h 80 rex-linux-wordmark-light.svg -o "$px/fedora_logo_med.png"
svg -h 47 rex-linux-wordmark-light.svg -o "$px/fedora-logo-small.png"
svg -h 80 rex-linux-wordmark-white.svg -o "$px/fedora_whitelogo_med.png"
cp rex-linux-wordmark-white.svg "$px/fedora_whitelogo.svg"
svg -h 43 rex-linux-wordmark-white.svg -o "$px/fedora-gdm-logo.png"
svg -w 128 -h 128 rex-linux-icon.svg -o "$px/fedora-logo-sprite.png"
cp rex-linux-icon.svg "$px/fedora-logo-sprite.svg"
svg -w 252 -h 252 rex-linux-glyph-white.svg -o "$px/system-logo-white.png"

# Boot splash watermark (shown under the spinner)
mkdir -p "$out/usr/share/plymouth/themes/spinner"
svg -h 48 rex-linux-wordmark.svg -o "$out/usr/share/plymouth/themes/spinner/watermark.png"

# Logo files Bazzite's tools read (fastfetch, update dialogs)
bz="$out/usr/share/ublue-os/bazzite"
mkdir -p "$bz"
cp rex-linux-glyph.svg "$bz/logo.svg"
cp logo.txt "$bz/logo.txt"
mkdir -p "$out/usr/share/rex"
cp rex-linux-*.svg "$out/usr/share/rex/"

echo "Rendered branding into $out"
