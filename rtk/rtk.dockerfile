# syntax=docker/dockerfile:1
FROM --platform=$BUILDPLATFORM dhi.io/debian-base:trixie-dev AS build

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
    mkdir -p /out/usr/local/bin; \
    if [ "${BUILDPLATFORM}" = "${TARGETPLATFORM}" ]; then \
        curl -fsSL "https://raw.githubusercontent.com/rtk-ai/rtk/${RTK_INSTALL_SH_REF}/install.sh" \
          | PATH="${RTK_INSTALL_DIR}:${PATH}" RTK_VERSION="v${RTK_VERSION}" sh; \
        mv "${RTK_INSTALL_DIR}/rtk" /out/usr/local/bin/rtk; \
        /out/usr/local/bin/rtk --version | grep -Fq "rtk ${RTK_VERSION}"; \
    else \
        case "${TARGETARCH}/${TARGETVARIANT}" in \
          amd64/*) target=x86_64 ;; \
          arm64/*) target=aarch64 ;; \
          *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
        esac; \
        url="https://github.com/rtk-ai/rtk/releases/download/v${RTK_VERSION}"; \
        archive="rtk-${target}-unknown-linux-musl.tar.gz"; \
        curl -fsSL "${url}/${archive}" -o "${archive}"; \
        curl -fsSL "${url}/checksums.txt" | grep -F "  ${archive}" | sha256sum -c -; \
        tar -xz -C /out/usr/local/bin -f "${archive}" rtk; \
    fi

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
ENV RTK_TELEMETRY_DISABLED="1" \
    RTK_PRO_HINT="0"
