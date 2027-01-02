# syntax=docker/dockerfile:1
FROM --platform=$BUILDPLATFORM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl gzip tar \
  && rm -rf /var/lib/apt/lists/*

ARG BUILDPLATFORM
ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG SHELLCHECK_VERSION

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*) target=x86_64 ;; \
      arm64/*) target=aarch64 ;; \
      arm/v6|arm/v7) target=armv6hf ;; \
      riscv64/*) target=riscv64 ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out/usr/local/bin; \
    curl -fsSL "https://github.com/koalaman/shellcheck/releases/download/v${SHELLCHECK_VERSION}/shellcheck-v${SHELLCHECK_VERSION}.linux.${target}.tar.gz" \
        | tar -xz -C /out/usr/local/bin --strip-components=1 "shellcheck-v${SHELLCHECK_VERSION}/shellcheck"; \
    chmod 0755 /out/usr/local/bin/shellcheck; \
    if [ "${BUILDPLATFORM}" = "${TARGETPLATFORM}" ]; then \
        /out/usr/local/bin/shellcheck --version | grep -Fxq "version: ${SHELLCHECK_VERSION}"; \
    fi

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
