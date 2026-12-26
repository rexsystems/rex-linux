# Leave nothing behind in /var or /tmp that bootc would complain about.
dnf5 clean all
rm -rf /var/lib/dnf /var/cache/* /tmp/* 2>/dev/null || true
find /var/log -type f -delete 2>/dev/null || true
