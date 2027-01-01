# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build

RUN apt-get update \
  && apt-get install -y --no-install-recommends bash ca-certificates curl tar \
  && rm -rf /var/lib/apt/lists/*

ARG ARBITRE_VERSION

RUN set -eux; \
    mkdir -p /out/usr/local/bin; \
    curl -fsSL "https://raw.githubusercontent.com/jdx/arbitre/7a7f6425ae6be844ae1f26b08d837b41a190ba15/scripts/download-arbitre.bash" \
        -o /tmp/download-arbitre.bash; \
    bash /tmp/download-arbitre.bash "${ARBITRE_VERSION}" /out/usr/local/bin; \
    /out/usr/local/bin/arbitre --version | grep -Fxq "${ARBITRE_VERSION}"

RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
