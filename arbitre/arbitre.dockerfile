# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl gzip tar \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG ARBITRE_VERSION

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*|arm64/*|386/*) target="${TARGETARCH}" ;; \
      arm/v6|arm/v7) target=armv6 ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out/usr/local/bin; \
    curl -fsSL "https://github.com/jdx/arbitre/releases/download/v${ARBITRE_VERSION}/arbitre_${ARBITRE_VERSION}_linux_${target}.tar.gz" \
        | tar -xz -C /out/usr/local/bin arbitre; \
    /out/usr/local/bin/arbitre --version | grep -Fxq "${ARBITRE_VERSION}"

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
