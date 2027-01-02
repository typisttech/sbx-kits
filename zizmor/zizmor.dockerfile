# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG ZIZMOR_VERSION

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*) target=x86_64 ;; \
      arm64/*) target=aarch64 ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /tmp/zizmor/bin; \
    curl -fsSL "https://github.com/zizmorcore/zizmor/releases/download/v${ZIZMOR_VERSION}/zizmor-${target}-unknown-linux-gnu.tar.gz" \
        | tar -xz -C /tmp/zizmor/bin; \
    mkdir -p /out/usr/local/bin; \
    mv /tmp/zizmor/bin/zizmor /out/usr/local/bin/zizmor;\
    /out/usr/local/bin/zizmor --version | grep -Fxq "zizmor ${ZIZMOR_VERSION}"

RUN set -eux; \
    mkdir -p /out/opt/zizmor; \
    curl --fail \
        --retry 10 \
        --retry-all-errors \
        --retry-delay 1 \
        --output /out/opt/zizmor/zizmor.yml \
        https://raw.githubusercontent.com/typisttech/.github/refs/heads/main/.github/zizmor.yml

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
ENV ZIZMOR_CONFIG="/opt/zizmor/zizmor.yml"
