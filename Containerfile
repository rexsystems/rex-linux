# Rex Linux: a Fedora desktop built on Bazzite (Universal Blue).
# Build one edition with, for example:
#   podman build --build-arg BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable \
#     --build-arg IMAGE_NAME=rex-linux-nvidia --build-arg DESKTOP=kde --build-arg GPU=nvidia \
#     --build-arg VERSION_TAG=45.20261226 -t rex-linux-nvidia .
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite:stable

FROM scratch AS ctx
COPY build_files /build_files
COPY system_files /system_files
COPY extra_rpms /extra_rpms

FROM ${BASE_IMAGE}

ARG IMAGE_NAME=rex-linux
ARG DESKTOP=kde
ARG GPU=amd
ARG VERSION_TAG=dev

LABEL org.opencontainers.image.title="Rex Linux" \
      org.opencontainers.image.description="A fast, customizable Fedora desktop by RexSystems, built on Bazzite" \
      org.opencontainers.image.source="https://github.com/rexsystems/rex-linux" \
      org.opencontainers.image.url="https://linux.rexsystems.me" \
      org.opencontainers.image.vendor="RexSystems" \
      org.opencontainers.image.licenses="Apache-2.0"

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    IMAGE_NAME="${IMAGE_NAME}" DESKTOP="${DESKTOP}" GPU="${GPU}" VERSION_TAG="${VERSION_TAG}" \
    /ctx/build_files/build.sh

RUN --mount=type=tmpfs,target=/run --network=none bootc container lint
