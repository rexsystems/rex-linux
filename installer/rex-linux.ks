# Rex Linux installer kickstart.
# Picks the right edition, installs it from ghcr.io/rexsystems, and prepares
# Secure Boot. Everything else (disk, user, language, time zone) is asked for
# in the normal installer screens.

%pre --log=/tmp/rex-pre.log
#!/bin/bash
set -x
desktop=kde
gpu=""
for arg in $(cat /proc/cmdline); do
    case "$arg" in
        rex.desktop=*) desktop="${arg#*=}" ;;
        rex.gpu=*) gpu="${arg#*=}" ;;
        rex.registry=*) registry="${arg#*=}" ;;
    esac
done
registry="${registry:-ghcr.io/rexsystems}"

# NVIDIA's open driver needs a GTX 16 or RTX 20 series card or newer
# (Turing, PCI device IDs from 0x1e00). Older NVIDIA cards get the AMD/Intel
# edition, which uses the nouveau driver.
if [ -z "$gpu" ]; then
    gpu=amd
    for dev in /sys/bus/pci/devices/*; do
        [ "$(cat "$dev/vendor")" = "0x10de" ] || continue
        case "$(cat "$dev/class")" in 0x03*) ;; *) continue ;; esac
        id=$(( $(cat "$dev/device") ))
        if [ "$id" -ge $(( 0x1e00 )) ]; then gpu=nvidia; fi
    done
fi

name=rex-linux
[ "$desktop" = gnome ] && name="$name-gnome"
[ "$gpu" = nvidia ] && name="$name-nvidia"
echo "Rex Linux edition: $name (desktop=$desktop gpu=$gpu)"

cat > /tmp/rex-source.ks <<KS
ostreecontainer --url=${registry}/${name}:latest --transport=registry --no-signature-verification
KS
%end

%include /tmp/rex-source.ks

# Compress the btrfs root, like Fedora Atomic and Bazzite do.
bootloader --append "rootflags=compress=zstd:1"

%post --log=/root/rex-secureboot.log
#!/bin/bash
# Queue Universal Blue's signing key for enrollment, so the kernel and NVIDIA
# driver load with Secure Boot on. On the next boot a blue "MOK management"
# screen asks to enroll it: pick Enroll MOK, then type the password
# universalblue.
set -x
if [ ! -d /sys/firmware/efi ]; then
    echo "Not booted with UEFI; nothing to enroll."
    exit 0
fi
if grep -qw rex.nomok /proc/cmdline; then
    echo "rex.nomok given; not enrolling."
    exit 0
fi
key=/etc/pki/akmods/certs/akmods-ublue.der
[ -f "$key" ] || exit 0
if mokutil --test-key "$key" 2>&1 | grep -q 'is already enrolled'; then
    echo "Key already enrolled."
    exit 0
fi
mokutil --timeout -1 || :
printf 'universalblue\nuniversalblue\n' | mokutil --import "$key" || :
%end
