# syntax=docker/dockerfile:1
ARG COMPOSER_VERSION
FROM docker.io/composer/composer:${COMPOSER_VERSION}-bin AS bin

FROM dhi.io/debian-base:trixie-dev AS build

COPY  files/ /out

COPY --from=bin /composer /out/usr/local/bin/composer

RUN set -eux; \
    chown -R 0:0 /out; \
    chown -R 1000:1000 /out/opt/composer;

FROM scratch
COPY --from=build /out/ /

ARG COMPOSER_FUND \
    COMPOSER_MEMORY_LIMIT \
    COMPOSER_NO_INTERACTION

ENV PATH="/composer/vendor/bin:${PATH}" \
    COMPOSER_HOME="/opt/composer" \
    COMPOSER_FUND="${COMPOSER_FUND}" \
    COMPOSER_MEMORY_LIMIT="${COMPOSER_MEMORY_LIMIT}" \
    COMPOSER_NO_INTERACTION="${COMPOSER_NO_INTERACTION}"
