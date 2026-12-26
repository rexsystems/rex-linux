# Rebuild the initramfs so the boot splash carries the Rex watermark.
# Same flags Bazzite uses, so Secure Boot and disk unlocking behave the same.
kernels=(/usr/lib/modules/*)
(( ${#kernels[@]} == 1 ))
kver=$(basename "${kernels[0]}")
initramfs="/usr/lib/modules/$kver/initramfs.img"

os_release=/usr/lib/os-release
tmp=$(mktemp)
cp "$os_release" "$tmp"
sed -Ei -e '/^((OSTREE_)?(IMAGE_)?VERSION|PRETTY_NAME|BUILD_ID|BOOTLOADER_NAME|IMAGE_ID)=/d' "$os_release"
DRACUT_NO_XATTR=1 /usr/bin/dracut --no-hostonly --kver "$kver" --reproducible --add fido2 -f "$initramfs"
cp "$tmp" "$os_release"
rm -f "$tmp"
chmod 0600 "$initramfs"
lsinitrd "$initramfs" > /tmp/initramfs-files.txt
grep -F 'plymouth/themes/spinner/watermark.png' /tmp/initramfs-files.txt
