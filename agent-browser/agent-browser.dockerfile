# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl git \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETARCH
ARG AGENT_BROWSER_VERSION

RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) target=x64 ;; \
      arm64) target=arm64 ;; \
      *) echo "unsupported TARGETARCH: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /tmp/agent-browser/bin; \
    curl -fsSL "https://github.com/vercel-labs/agent-browser/releases/download/v${AGENT_BROWSER_VERSION}/agent-browser-linux-${target}" \
        -o /tmp/agent-browser/bin/agent-browser; \
    chmod +x /tmp/agent-browser/bin/agent-browser; \
    mkdir -p /out/usr/local/bin; \
    mv /tmp/agent-browser/bin/agent-browser /out/usr/local/bin/agent-browser;\
    /out/usr/local/bin/agent-browser --version | grep -Fq "agent-browser ${AGENT_BROWSER_VERSION}"

RUN set -eux; \
    mkdir -p /tmp/agent-browser/repo; \
    git clone \
        --depth 1 \
        --filter=blob:none \
        --sparse \
        --branch "v${AGENT_BROWSER_VERSION}" \
        https://github.com/vercel-labs/agent-browser.git \
        /tmp/agent-browser/src; \
    git -C /tmp/agent-browser/src sparse-checkout set skill-data; \
    mkdir -p /out/opt/agent-browser; \
    cp -r /tmp/agent-browser/src/skill-data /out/opt/agent-browser/

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
ENV AGENT_BROWSER_CA_CERT="/opt/agent-browser/sbx-proxy-ca.crt" \
    AGENT_BROWSER_NO_VERSION_CHECK="1" \
    AGENT_BROWSER_SKILLS_DIR="/opt/agent-browser/skill-data"
