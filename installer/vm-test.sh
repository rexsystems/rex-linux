#!/usr/bin/bash
# CI test: install Rex Linux from a test ISO into a VM, boot it, check it.
#   installer/vm-test.sh TEST.iso OUTDIR
# Needs qemu-system-x86_64 with KVM, OVMF and ImageMagick.
set -euo pipefail
iso=$(realpath "$1")
outdir=$(realpath -m "$2")
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$outdir"
cd "$outdir"

code=/usr/share/OVMF/OVMF_CODE_4M.fd
cp /usr/share/OVMF/OVMF_VARS_4M.fd vars.fd
qemu-img create -f qcow2 disk.qcow2 64G >/dev/null

# shellcheck disable=SC2054
qemu_base=(qemu-system-x86_64 -machine q35,accel=kvm -cpu host -smp 4 -m 6144
    -drive "if=pflash,format=raw,readonly=on,file=$code"
    -drive "if=pflash,format=raw,file=vars.fd"
    -drive file=disk.qcow2,if=virtio,format=qcow2
    -nic user,model=virtio-net-pci
    -device virtio-vga -display none)

shot() { # name
    if python3 "$here/qmp.py" "$outdir/qmp.sock" screendump "$outdir/$1.ppm" >/dev/null 2>&1; then
        convert "$outdir/$1.ppm" "$outdir/$1.png" || true
        rm -f "$outdir/$1.ppm"
    fi
}

echo "== Installing (up to 75 minutes)"
"${qemu_base[@]}" -cdrom "$iso" -boot order=d \
    -serial file:install-serial.log -qmp "unix:$outdir/qmp.sock,server,nowait" &
qpid=$!
start=$SECONDS
while kill -0 "$qpid" 2>/dev/null; do
    sleep 30
    elapsed=$(( SECONDS - start ))
    (( elapsed % 300 < 30 )) && shot "install-$(( elapsed / 60 ))min"
    if (( elapsed > 4500 )); then
        echo "Install timed out"; shot install-timeout
        python3 "$here/qmp.py" "$outdir/qmp.sock" quit || kill "$qpid"
        tail -50 install-serial.log; exit 1
    fi
done
wait "$qpid" || true
echo "Install finished after $(( (SECONDS - start) / 60 )) minutes"
tail -20 install-serial.log | tr -d '\r' || true

echo "== Booting the installed system"
rm -f qmp.sock
"${qemu_base[@]}" -serial file:boot-serial.log -qmp "unix:$outdir/qmp.sock,server,nowait" &
qpid=$!
start=$SECONDS
result=fail
early=no
while (( SECONDS - start < 4200 )); do
    sleep 15
    if [[ $early == no ]] && grep -q "REX-TEST: desktop-up" boot-serial.log 2>/dev/null; then
        sleep 40; shot desktop-early; early=yes
    fi
    if grep -q "REX-TEST: end" boot-serial.log 2>/dev/null; then result=pass; break; fi
    kill -0 "$qpid" 2>/dev/null || break
    (( (SECONDS - start) % 300 < 15 )) && shot "boot-$(( (SECONDS - start) / 60 ))min"
done
sleep 20   # let the desktop settle for the picture
shot desktop
python3 "$here/qmp.py" "$outdir/qmp.sock" quit >/dev/null 2>&1 || kill "$qpid" 2>/dev/null || true
wait "$qpid" 2>/dev/null || true

tr -d '\r' < boot-serial.log | grep "REX-TEST:\|REX-PROGRESS:" | tee report.txt || true
rm -f disk.qcow2 vars.fd
[[ "$result" == pass ]] || { echo "The installed system never reported back"; exit 1; }
grep -q "REX-TEST: os Rex Linux" report.txt
grep -q "REX-TEST: desktop .* running" report.txt
grep -q "REX-TEST: apps tarn-.* azalea-" report.txt
grep -q "REX-TEST: flatpaks .*org.mozilla.firefox" report.txt
grep -q "REX-TEST: swappiness 180 qdisc fq tcp bbr nmi 0" report.txt
# nvidia-cdi-refresh needs a real NVIDIA card, which the VM does not have.
if grep "REX-TEST: failed" report.txt | sed -E "s/nvidia-cdi-refresh\.(path|service)//g" | grep -q "failed .*[a-z]"; then echo "Some services failed"; grep "REX-TEST: failed" report.txt; exit 1; fi
echo "VM test passed"
