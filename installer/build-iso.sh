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

dnf -y -q install lorax xorriso mtools cpio gzip gnupg2 librsvg2-tools fedora-gpg-keys python3 >/dev/null

mkdir -p "$cache"
listing=$(curl -fsSL --retry 5 "$mirror/")
iso_name=$(grep -oE "Fedora-Everything-netinst-x86_64-${FEDORA}-[0-9.]+\.iso" <<<"$listing" | sort -u | tail -1)
sum_name=$(grep -oE "Fedora-Everything-${FEDORA}-[0-9.]+-x86_64-CHECKSUM" <<<"$listing" | sort -u | tail -1)
[[ -n "$iso_name" && -n "$sum_name" ]] || { echo "Can't find the Fedora $FEDORA netinstall ISO at $mirror" >&2; exit 1; }
[[ -f "$cache/$iso_name" ]] || curl -fSL --retry 5 -o "$cache/$iso_name" "$mirror/$iso_name"
curl -fsSL --retry 5 -o "$cache/$sum_name" "$mirror/$sum_name"

# Check Fedora's signature on the checksum file, then the ISO's checksum.
keyring=$(mktemp)
gpg --dearmor < "/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-${FEDORA}-primary" > "$keyring"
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
brand=$here/../branding
rsvg-convert -h 140 "$brand/rex-linux-glyph-white.svg" -o "$prod/usr/share/anaconda/pixmaps/sidebar-logo.png"
for img in sidebar-bg topbar-bg; do
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><rect width="64" height="64" fill="#100e0b"/></svg>' \
        | rsvg-convert -w 64 -h 64 -o "$prod/usr/share/anaconda/pixmaps/$img.png"
done
(cd "$prod" && find . | cpio -o -H newc --quiet | gzip -9) > "$work/updates.img"

# Embed the kickstart and the branding.
args=(--ks "$ks" --updates "$work/updates.img" -V "$volid")
[[ -n "$extra_args" ]] && args+=(-c "$extra_args")
mkksiso "${args[@]}" "$cache/$iso_name" "$work/stage1.iso"

# Rebrand the boot menus: the BIOS and UEFI grub.cfg on the ISO, and the copy
# inside the EFI boot image that UEFI firmware actually starts from.
cd "$work"
xorriso -osirrox on -indev stage1.iso \
    -extract /boot/grub2/grub.cfg bios.cfg \
    -extract /EFI/BOOT/grub.cfg efi.cfg \
    -extract /images/efiboot.img efiboot.img 2>/dev/null
chmod u+w bios.cfg efi.cfg efiboot.img
python3 "$here/grub_menu.py" bios.cfg "$timeout"
python3 "$here/grub_menu.py" efi.cfg "$timeout"
mcopy -o -i efiboot.img efi.cfg ::/EFI/BOOT/grub.cfg
grep -q "Install Rex Linux (KDE Plasma)" efi.cfg
grep -q "inst.ks=" efi.cfg
xorriso -indev stage1.iso -outdev "$out" -boot_image any replay \
    -map bios.cfg /boot/grub2/grub.cfg \
    -map efi.cfg /EFI/BOOT/grub.cfg \
    -map efiboot.img /images/efiboot.img 2>&1 | tail -3
implantisomd5 --force "$out" >/dev/null

echo "Built $out from $iso_name"
ls -la "$out"
