# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETPLATFORM
ARG TARGETARCH
ARG TARGETVARIANT
ARG GH_STACK_VERSION

RUN set -eux; \
    case "${TARGETARCH}/${TARGETVARIANT}" in \
      amd64/*|arm64/*|386/*|arm/v7) ;; \
      *) echo "unsupported platform: ${TARGETPLATFORM}" >&2; exit 1 ;; \
    esac; \
    mkdir -p /out/opt/gh-stack; \
    curl -fsSL "https://github.com/github/gh-stack/releases/download/v${GH_STACK_VERSION}/linux-${TARGETARCH}" \
        -o /out/opt/gh-stack/gh-stack; \
    chmod 0755 /out/opt/gh-stack/gh-stack; \
    /out/opt/gh-stack/gh-stack --version | grep -Fxq "gh stack version ${GH_STACK_VERSION}"

RUN chown -R 0:0 /out

FROM alpine:3 AS skill

RUN apk add --no-cache ca-certificates git github-cli

ARG GH_STACK_VERSION

RUN --mount=type=secret,id=GH_TOKEN,env=GH_TOKEN,required=true \
    gh skill install github/gh-stack skills/gh-stack --pin "v${GH_STACK_VERSION}" --dir /out/opt/gh-stack/skills

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
COPY --from=skill /out/ /
ENV GH_STACK_NO_UPDATE_NOTIFIER=1
