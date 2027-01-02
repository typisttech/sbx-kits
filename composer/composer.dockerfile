# syntax=docker/dockerfile:1
FROM dhi.io/php:8-alpine-dev AS build

COPY  files/ /out

ARG COMPOSER_VERSION

RUN set -eux; \
    mkdir -p /tmp/composer/bin; \
    EXPECTED_CHECKSUM="$(php -r 'copy("https://composer.github.io/installer.sig", "php://stdout");')"; \
    php -r "copy('https://getcomposer.org/installer', 'composer-setup.php');"; \
    ACTUAL_CHECKSUM="$(php -r "echo hash_file('sha384', 'composer-setup.php');")"; \
    if [ "${EXPECTED_CHECKSUM}" != "${ACTUAL_CHECKSUM}" ]; then \
        echo 'ERROR: Invalid installer checksum' >&2; \
        rm -f composer-setup.php; \
        exit 1; \
    fi; \
    php composer-setup.php \
        --version "${COMPOSER_VERSION}" \
        --install-dir /tmp/composer/bin \
        --filename composer; \
    rm -f composer-setup.php; \
    chmod 0755 /tmp/composer/bin/composer; \
    /tmp/composer/bin/composer --version | cut -d ' ' -f1-3 | grep -Fxq "Composer version ${COMPOSER_VERSION}"; \
    mkdir -p /out/usr/local/bin; \
    mv /tmp/composer/bin/composer /out/usr/local/bin/composer

RUN set -eux; \
    chown -R 0:0 /out; \
    chown -R 1000:1000 /out/opt/composer;

FROM scratch
COPY --from=build /out/ /

ARG COMPOSER_FUND \
    COMPOSER_MEMORY_LIMIT \
    COMPOSER_NO_INTERACTION

ENV PATH="/opt/composer/vendor/bin:${PATH}" \
    COMPOSER_HOME="/opt/composer" \
    COMPOSER_FUND="${COMPOSER_FUND}" \
    COMPOSER_MEMORY_LIMIT="${COMPOSER_MEMORY_LIMIT}" \
    COMPOSER_NO_INTERACTION="${COMPOSER_NO_INTERACTION}"
