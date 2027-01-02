# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl git \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG AGENT_BROWSER_VERSION

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*) target=x64 ;; \
      arm64/*) target=arm64 ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /tmp/agent-browser/bin; \
    curl -fsSL "https://github.com/vercel-labs/agent-browser/releases/download/v${AGENT_BROWSER_VERSION}/agent-browser-linux-${target}" \
        -o /tmp/agent-browser/bin/agent-browser; \
    chmod 0755 /tmp/agent-browser/bin/agent-browser; \
    mkdir -p /out/usr/local/bin; \
    mv /tmp/agent-browser/bin/agent-browser /out/usr/local/bin/agent-browser;\
    /out/usr/local/bin/agent-browser --version | grep -Fxq "agent-browser ${AGENT_BROWSER_VERSION}"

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

FROM alpine:3 AS skill

RUN apk add --no-cache ca-certificates git github-cli

ARG AGENT_BROWSER_VERSION

RUN --mount=type=secret,id=GH_TOKEN,env=GH_TOKEN,required=true \
    gh skill install vercel-labs/agent-browser skills/agent-browser --pin "v${AGENT_BROWSER_VERSION}" --dir /out/opt/agent-browser/skills

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
COPY --from=skill /out/ /
ENV AGENT_BROWSER_CA_CERT="/opt/agent-browser/sbx-proxy-ca.crt" \
    AGENT_BROWSER_NO_VERSION_CHECK="1" \
    AGENT_BROWSER_SKILLS_DIR="/opt/agent-browser/skill-data"
