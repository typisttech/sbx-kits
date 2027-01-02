# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG GO_VERSION

# Unpack the official release under /out, then check the binary reports the
# version this kit claims to provide. A wrong pin fails the build.
RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      arm/v6|arm/v7) target=armv6l ;; \
      arm/*) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
      *) target="${TARGETARCH}" ;; \
    esac; \
    mkdir -p /out/usr/local; \
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${target}.tar.gz" \
      | tar -xz -C /out/usr/local; \
    /out/usr/local/go/bin/go version | grep -Fq "go${GO_VERSION} "

ENV GOPATH="/go"

ARG GOVULNCHECK_VERSION

RUN set -eux; \
    /out/usr/local/go/bin/go install golang.org/x/vuln/cmd/govulncheck@v${GOVULNCHECK_VERSION}; \
    /go/bin/govulncheck --version | grep -Fxq "Scanner: govulncheck@v${GOVULNCHECK_VERSION}"; \
    mkdir -p /out/opt/go/bin; \
    mv /go/bin/govulncheck /out/opt/go/bin/govulncheck

RUN set -eux; \
    chown -R 0:0 /out; \
    chown -R 1000:1000 /out/opt/go;

# The mixin's layer: /usr/local/go, /opt/go/bin, and nothing else.
FROM scratch
COPY --from=build /out/ /
ENV PATH="/opt/go/bin:/usr/local/go/bin:${PATH}" \
    GOPATH="/opt/go"
