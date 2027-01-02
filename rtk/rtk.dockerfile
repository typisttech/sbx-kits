# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

ENV RTK_INSTALL_DIR="/tmp/rtk/bin"
ARG BUILDPLATFORM
ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG RTK_VERSION
ARG RTK_INSTALL_SH_REF

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*|arm64/*) ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://raw.githubusercontent.com/rtk-ai/rtk/${RTK_INSTALL_SH_REF}/install.sh" \
      | PATH="${RTK_INSTALL_DIR}:${PATH}" RTK_VERSION="v${RTK_VERSION}" sh; \
    mkdir -p /out/usr/local/bin; \
    mv "${RTK_INSTALL_DIR}/rtk" /out/usr/local/bin/rtk;\
    /out/usr/local/bin/rtk --version | grep -Fq "rtk ${RTK_VERSION}"

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
ENV RTK_TELEMETRY_DISABLED="1" \
    RTK_PRO_HINT="0"
