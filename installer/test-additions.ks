# Added to the installer kickstart for the automated test in CI only.
text
lang en_US.UTF-8
keyboard us
timezone UTC --utc
zerombr
clearpart --all --initlabel --disklabel=gpt
autopart --type=btrfs
rootpw --lock
user --name=rex --password=rex --plaintext --groups=wheel
poweroff
# A text-mode install would otherwise boot to a text login.
xconfig --startxonboot

%pre --log=/tmp/rex-test-pre.log
#!/bin/bash
# Let the installer pull from the CI runner's local registry over plain HTTP.
mkdir -p /etc/containers/registries.conf.d
cat > /etc/containers/registries.conf.d/99-rex-test.conf <<CONF
[[registry]]
location = "10.0.2.2:5000"
insecure = true
CONF
%end

%post --log=/root/rex-test-post.log
#!/bin/bash
set -x
# Same trust for the installed system, so it could update from the test registry.
mkdir -p /etc/containers/registries.conf.d
cp /etc/containers/registries.conf.d/99-rex-test.conf /etc/containers/registries.conf.d/ 2>/dev/null || cat > /etc/containers/registries.conf.d/99-rex-test.conf <<CONF
[[registry]]
location = "10.0.2.2:5000"
insecure = true
CONF

systemctl set-default graphical.target

# Keep Steam's sign-in window out of the test's desktop pictures.
rm -f /etc/skel/.config/autostart/steam.desktop /var/home/rex/.config/autostart/steam.desktop

# Log in automatically so CI can take a picture of the desktop.
mkdir -p /etc/plasmalogin.conf.d /etc/gdm
cat > /etc/plasmalogin.conf.d/90-rex-test.conf <<CONF
[Autologin]
User=rex
Session=plasma
CONF
if [ -f /etc/gdm/custom.conf ]; then
    sed -i '/^\[daemon\]/a AutomaticLoginEnable=True\nAutomaticLogin=rex' /etc/gdm/custom.conf
else
    printf '[daemon]\nAutomaticLoginEnable=True\nAutomaticLogin=rex\n' > /etc/gdm/custom.conf
fi

# Report what booted to the serial console, which CI reads. Starts early and
# prints progress every minute, so a slow or stuck boot can be diagnosed.
cat > /etc/rex-test-report.sh <<'SH'
#!/bin/bash
exec > /dev/ttyS0 2>&1
echo "REX-TEST: begin"
for i in $(seq 1 45); do
    if pgrep -x plasmashell >/dev/null || pgrep -x gnome-shell >/dev/null; then break; fi
    echo "REX-PROGRESS: minute $i dm=$(systemctl is-active display-manager.service) state=$(systemctl is-system-running)"
    systemctl list-jobs --no-pager --no-legend | head -8 | sed 's/^/REX-PROGRESS:   job /'
    sleep 60
done
echo "REX-TEST: desktop-up"
sleep 20
# Give the first-boot app setup up to 20 minutes to finish.
for i in $(seq 1 40); do
    [ -e /var/lib/rex/default-flatpaks-installed ] && break
    sleep 30
done
echo "REX-TEST: os $(. /etc/os-release; echo "$PRETTY_NAME | $VARIANT | $VERSION")"
echo "REX-TEST: kernel $(uname -r)"
echo "REX-TEST: booted $(bootc status --format json 2>/dev/null | jq -r '.status.booted.image.image.image')"
echo "REX-TEST: state $(systemctl is-system-running)"
echo "REX-TEST: failed $(systemctl --failed --no-legend --plain | awk '{print $1}' | tr '\n' ' ')"
echo "REX-TEST: dm $(systemctl is-active display-manager.service) $(readlink /etc/systemd/system/display-manager.service)"
if pgrep -x plasmashell >/dev/null; then echo "REX-TEST: desktop plasmashell running"; fi
if pgrep -x gnome-shell >/dev/null; then echo "REX-TEST: desktop gnome-shell running"; fi
echo "REX-TEST: rex $(rex version)"
echo "REX-TEST: apps $(rpm -q tarn azalea cairn | tr '\n' ' ')"
echo "REX-TEST: swappiness $(sysctl -n vm.swappiness) qdisc $(sysctl -n net.core.default_qdisc) tcp $(sysctl -n net.ipv4.tcp_congestion_control) nmi $(sysctl -n kernel.nmi_watchdog)"
echo "REX-TEST: lookandfeel $(kreadconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage 2>/dev/null)"
echo "REX-TEST: flatpaks $(flatpak list --app --columns=application 2>/dev/null | tr '\n' ' ')"
journalctl -b -p err --no-pager -q | tail -25 | sed 's/^/REX-TEST: err /'
for pid in $(coredumpctl list --no-legend --no-pager 2>/dev/null | awk '{print $5}'); do
    coredumpctl info --no-pager "$pid" 2>/dev/null | grep -E '^ *(Command Line|Executable|Unit|User Unit|Slice|Signal):' | tr -s ' ' | tr '\n' ';' | sed 's/^/REX-TEST: crash /'
    echo
done
echo "REX-TEST: end"
SH
chmod +x /etc/rex-test-report.sh
cat > /etc/systemd/system/rex-test-report.service <<'UNIT'
[Unit]
Description=Report Rex Linux test results to the serial console
After=basic.target
[Service]
Type=simple
Environment=HOME=/root
ExecStart=/etc/rex-test-report.sh
[Install]
WantedBy=multi-user.target
UNIT
systemctl enable rex-test-report.service
%end
