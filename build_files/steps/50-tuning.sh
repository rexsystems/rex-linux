# Boot faster: nothing on a desktop needs to wait for the network before the
# login screen. Services that really need it still order themselves after it.
systemctl disable NetworkManager-wait-online.service

# Default apps from Flathub on first boot (Firefox and friends), since the
# small installer doesn't carry them.
systemctl enable rex-flatpak-setup.service
