# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build
COPY  files/ /src

RUN set -eux; \
    files=( \
        toptal.gitignore \
        ansible.gitignore \
        macos.gitignore \
        mise.gitignore \
        custom.gitignore \
    ); \
    output="/out/opt/git/ignore"; \
    mkdir -p "$(dirname "${output}")"; \
    : > "${output}"; \
    for f in "${files[@]}"; do \
        file="/src/gitignores/${f}"; \
        if [[ ! -f "${file}" ]]; then \
            echo "Error: missing file: ${file}" >&2; \
            exit 1; \
        fi; \
        { \
            echo ""; \
            cat "${file}"; \
            echo ""; \
        } >> "${output}"; \
    done; \
    chmod 644 "${output}"; \
    chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
