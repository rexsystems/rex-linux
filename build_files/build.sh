#!/usr/bin/bash
# Builds Rex Linux on top of a Bazzite image. Runs inside the Containerfile.
set -xeuo pipefail

export CTX=/ctx
: "${IMAGE_NAME:?}" "${DESKTOP:?}" "${GPU:?}" "${VERSION_TAG:?}"

echo "::group::Copy Rex files"
cp -a "$CTX/system_files/shared/." /
if [[ -d "$CTX/system_files/$DESKTOP" ]]; then
    cp -a "$CTX/system_files/$DESKTOP/." /
fi
echo "::endgroup::"

for step in "$CTX"/build_files/steps/*.sh; do
    echo "::group::$(basename "$step")"
    bash -xeuo pipefail "$step"
    echo "::endgroup::"
done
