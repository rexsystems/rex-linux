# Fail the build if anything Rex depends on is missing.
grep -q '^NAME="Rex Linux"' /usr/lib/os-release
jq -e --arg n "$IMAGE_NAME" '."image-name" == $n' /usr/share/ublue-os/image-info.json
test -x /usr/bin/rex
bash -n /usr/bin/rex
rex help >/dev/null
test -s /usr/share/backgrounds/rex/rex-ember.png
test -s /usr/share/icons/hicolor/scalable/apps/rex-linux-logo.svg
test -s /usr/share/plymouth/themes/spinner/watermark.png
cmp /ctx/system_files/shared/usr/share/plymouth/themes/spinner/watermark.png /usr/share/plymouth/themes/spinner/watermark.png
test "$(systemctl is-enabled NetworkManager-wait-online.service || true)" = disabled
test "$(systemctl is-enabled rex-flatpak-setup.service)" = enabled
test -s "/usr/share/rex/flatpaks/${DESKTOP}.list"
sysctl_file=/etc/sysctl.d/90-rex.conf; test -s "$sysctl_file"

kver=$(basename /usr/lib/modules/*)
if [[ "$GPU" == nvidia ]]; then
    # The NVIDIA modules must carry Universal Blue's signature so they load
    # with Secure Boot once its key is enrolled.
    mod=$(find "/usr/lib/modules/$kver" -name 'nvidia.ko*' | head -1)
    test -n "$mod"
    signer=$(modinfo -F signer "$mod")
    echo "nvidia.ko signed by: $signer"
    test -n "$signer"
fi

if [[ "$DESKTOP" == kde ]]; then
    test -d /usr/share/plasma/look-and-feel/com.rexsystems.ember.desktop
    test "$(kreadconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage)" = com.rexsystems.ember.desktop
    test -s /usr/share/color-schemes/RexEmber.colors
fi
echo "Rex Linux checks passed for $IMAGE_NAME"
