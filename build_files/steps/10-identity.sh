# Name the system Rex Linux: os-release, image-info.json and system-release.
FEDORA_VERSION=$(rpm -E %fedora)
case "$DESKTOP" in
    kde) VARIANT_NAME="KDE Plasma" ;;
    gnome) VARIANT_NAME="GNOME" ;;
esac
[[ "$GPU" == nvidia ]] && VARIANT_NAME+=" with NVIDIA"
VERSION_PRETTY="${VERSION_TAG}"

# Tools like `rex edition`, ujust and the update helper read this file.
cat > /usr/share/ublue-os/image-info.json <<JSON
{
  "image-name": "${IMAGE_NAME}",
  "image-vendor": "rexsystems",
  "image-ref": "ostree-image-signed:docker://ghcr.io/rexsystems/${IMAGE_NAME}",
  "image-tag": "latest",
  "image-branch": "stable",
  "base-image-name": "${DESKTOP}",
  "fedora-version": "${FEDORA_VERSION}",
  "version": "${VERSION_TAG}",
  "version-pretty": "${VERSION_PRETTY}"
}
JSON

# shellcheck disable=SC1091
source /usr/lib/os-release
cat > /usr/lib/os-release <<OSR
NAME="Rex Linux"
VERSION="${VERSION_TAG} (${VARIANT_NAME})"
RELEASE_TYPE=stable
ID=rex-linux
ID_LIKE="fedora"
VERSION_ID=${VERSION_ID}
VERSION_CODENAME=""
PRETTY_NAME="Rex Linux ${FEDORA_VERSION}"
ANSI_COLOR="0;38;2;254;82;24"
LOGO=rex-linux-logo
CPE_NAME="cpe:/o:rexsystems:rex-linux:${FEDORA_VERSION}"
DEFAULT_HOSTNAME="rex"
HOME_URL="https://linux.rexsystems.me"
DOCUMENTATION_URL="https://linux.rexsystems.me/docs"
SUPPORT_URL="https://github.com/rexsystems/rex-linux/discussions"
BUG_REPORT_URL="https://github.com/rexsystems/rex-linux/issues"
SUPPORT_END=${SUPPORT_END:-}
VARIANT="${VARIANT_NAME}"
VARIANT_ID=${IMAGE_NAME}
OSTREE_VERSION='${VERSION_TAG}'
BUILD_ID="${VERSION_PRETTY}"
BOOTLOADER_NAME="Rex Linux ${VERSION_TAG}"
IMAGE_ID="${IMAGE_NAME}-${VERSION_TAG}"
OSR

echo "Rex Linux release ${FEDORA_VERSION}" > /etc/system-release
