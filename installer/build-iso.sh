#!/usr/bin/bash
# Builds a Rex Linux installer ISO from Fedora's official netinstall ISO.
# Runs on Fedora (CI uses a privileged fedora container, because rebuilding
# the EFI boot image needs loop devices).
#
#   installer/build-iso.sh OUTPUT.iso KICKSTART [EXTRA_KERNEL_ARGS] [GRUB_TIMEOUT]
#
# The ISO is small: the installer downloads Rex Linux from ghcr.io/rexsystems.
set -euo pipefail

out=$(realpath -m "$1")
ks=$(realpath "$2")
extra_args=${3:-}
timeout=${4:-10}
here=$(cd "$(dirname "$0")" && pwd)
FEDORA=${FEDORA:-45}
cache=${ISO_CACHE:-/var/tmp/rex-iso-cache}
volid="Rex-Linux-${FEDORA}-x86_64"
mirror="https://dl.fedoraproject.org/pub/fedora/linux/releases/${FEDORA}/Everything/x86_64/iso"

dnf -y -q install lorax xorriso cpio gzip gnupg2 librsvg2-tools python3 >/dev/null 2>&1

mkdir -p "$cache"
listing=$(curl -fsSL --retry 5 "$mirror/")
iso_name=$(grep -oE "Fedora-Everything-netinst-x86_64-${FEDORA}-[0-9.]+\.iso" <<<"$listing" | sort -u | tail -1)
sum_name=$(grep -oE "Fedora-Everything-${FEDORA}-[0-9.]+-x86_64-CHECKSUM" <<<"$listing" | sort -u | tail -1)
[[ -n "$iso_name" && -n "$sum_name" ]] || { echo "Can't find the Fedora $FEDORA netinstall ISO at $mirror" >&2; exit 1; }
[[ -f "$cache/$iso_name" ]] || curl -fsSL --retry 5 -o "$cache/$iso_name" "$mirror/$iso_name"
curl -fsSL --retry 5 -o "$cache/$sum_name" "$mirror/$sum_name"

# Check Fedora's signature on the checksum file, then the ISO's checksum.
# Fedora's documented check: their keyring from fedoraproject.org, then gpgv.
keyring=$(mktemp)
curl -fsSL --retry 5 https://fedoraproject.org/fedora.gpg -o "$keyring.asc"
if head -c 64 "$keyring.asc" | grep -q "BEGIN PGP"; then
    gpg --dearmor < "$keyring.asc" > "$keyring"
else
    cp "$keyring.asc" "$keyring"
fi
rm -f "$keyring.asc"
gpgv --keyring "$keyring" "$cache/$sum_name"
(cd "$cache" && grep -F "($iso_name)" "$sum_name" | sha256sum -c -)

work=$(mktemp -d)
trap 'rm -rf "$work" "$keyring"' EXIT

# Installer branding: an updates image that renames the installer and swaps
# its sidebar artwork. Anaconda overlays it onto its own files at boot.
prod=$work/product
mkdir -p "$prod/usr/lib" "$prod/usr/share/anaconda/pixmaps"
cat > "$prod/usr/lib/os-release" <<OSR
NAME="Rex Linux"
VERSION="${FEDORA}"
ID=fedora
VERSION_ID=${FEDORA}
PRETTY_NAME="Rex Linux ${FEDORA}"
ANSI_COLOR="0;38;2;254;82;24"
HOME_URL="https://linux.rexsystems.me"
BUG_REPORT_URL="https://github.com/rexsystems/rex-linux/issues"
OSR
# Older installers take the product name from /.buildstamp instead.
cat > "$prod/.buildstamp" <<STAMP
[Main]
Product=Rex Linux
Version=${FEDORA}
BugURL=https://github.com/rexsystems/rex-linux/issues
IsFinal=True
UUID=$(date -u +%Y%m%d%H%M).x86_64
Variant=Everything
[Compose]
Lorax=mkksiso
STAMP
brand=$here/../branding
px=$prod/usr/share/anaconda/pixmaps
# Sidebar logo with room around it, on the ink sidebar; ink top bar.
rsvg-convert -h 96 "$brand/rex-linux-glyph.svg" -o "$work/glyph.png"
python3 - "$work/glyph.png" "$px/sidebar-logo.png" <<'PY'
import base64, subprocess, sys
src, dst = sys.argv[1], sys.argv[2]
b64 = base64.b64encode(open(src, "rb").read()).decode()
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="180" height="160">'
       f'<image x="36" y="32" height="96" width="109" xlink:href="data:image/png;base64,{b64}"/></svg>')
subprocess.run(["rsvg-convert", "-o", dst], input=svg.encode(), check=True)
PY
printf '<svg xmlns="http://www.w3.org/2000/svg" width="600" height="2400"><rect width="600" height="2400" fill="#100e0b"/></svg>' \
    | rsvg-convert -o "$px/sidebar-bg.png"
printf '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect width="64" height="64" fill="#100e0b"/></svg>' \
    | rsvg-convert -o "$px/topbar-bg.png"
(cd "$prod" && find . | cpio -o -H newc --quiet | gzip -9) > "$work/updates.img"

# Rebrand the boot menus first. mkksiso then rebuilds the EFI boot image from
# these files and adds the kickstart, volume label and kernel options to every
# entry.
cd "$work"
xorriso -osirrox on -indev "$cache/$iso_name" \
    -extract /boot/grub2/grub.cfg bios.cfg \
    -extract /EFI/BOOT/grub.cfg efi.cfg 2>/dev/null
chmod u+w bios.cfg efi.cfg
python3 "$here/grub_menu.py" bios.cfg "$timeout"
python3 "$here/grub_menu.py" efi.cfg "$timeout"
xorriso -indev "$cache/$iso_name" -outdev stage0.iso -boot_image any replay \
    -map bios.cfg /boot/grub2/grub.cfg \
    -map efi.cfg /EFI/BOOT/grub.cfg 2>&1 | tail -2

args=(--ks "$ks" --updates "$work/updates.img" -V "$volid")
[[ -n "$extra_args" ]] && args+=(-c "$extra_args")
rm -f "$out"
mkksiso "${args[@]}" stage0.iso "$out"

# Check the result: both menus renamed, kickstart wired in, and the EFI boot
# image carries the same menu.
xorriso -osirrox on -indev "$out" -extract /EFI/BOOT/grub.cfg check-efi.cfg \
    -extract /boot/grub2/grub.cfg check-bios.cfg 2>/dev/null
for cfg in check-efi.cfg check-bios.cfg; do
    grep -q "Install Rex Linux (KDE Plasma)" "$cfg"
    grep -q "Install Rex Linux (GNOME)" "$cfg"
    grep -q "inst.ks=" "$cfg"
    if grep -q "rd.live.check" "$cfg"; then echo "media check entry still in $cfg" >&2; exit 1; fi
done
cat check-efi.cfg

echo "Built $out from $iso_name"
ls -la "$out"
