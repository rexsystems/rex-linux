# Boot faster: nothing on a desktop needs to wait for the network before the
# login screen. Services that really need it still order themselves after it.
systemctl disable NetworkManager-wait-online.service
