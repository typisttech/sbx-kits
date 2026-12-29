# syntax=docker/dockerfile:1
FROM scratch
COPY --chmod=0555 prepare.py /opt/codex-guidance/prepare.py
