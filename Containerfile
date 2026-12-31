ARG BASE_IMAGE="ghcr.io/ublue-os/bluefin"
ARG TAG_VERSION="stable-daily"

FROM ghcr.io/bpbeatty/config:latest as config
FROM scratch AS ctx
COPY build_files /
COPY system_files /
COPY cosign.pub /

# Base Image
FROM ${BASE_IMAGE}:${TAG_VERSION} as base

ARG BASE_IMAGE="bluefin"
ARG IMAGE="bluefin"
ARG SET_X=""
ARG VERSION="bos"

#ifdef DESKTOP
ENV IMAGE_FLAVOR=desktop
#endif
#ifdef BAZZITE
ENV IMAGE_FLAVOR=bazzite
#endif
#ifdef CORE
ENV IMAGE_FLAVOR=core
#endif

RUN --mount=type=bind,from=ctx,src=/,target=/ctx,rw \
    --mount=type=bind,from=config,src=/rpms,dst=/ctx/rpms/config \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
