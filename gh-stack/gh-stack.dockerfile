# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*

ARG TARGETARCH
ARG GH_STACK_VERSION

RUN set -eux; \
    mkdir -p /out/opt/gh-stack; \
    curl -fsSL "https://github.com/github/gh-stack/releases/download/v${GH_STACK_VERSION}/linux-${TARGETARCH}" \
        -o /out/opt/gh-stack/gh-stack; \
    chmod +x /out/opt/gh-stack/gh-stack; \
    /out/opt/gh-stack/gh-stack --version | grep -Fxq "gh stack version ${GH_STACK_VERSION}"

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
