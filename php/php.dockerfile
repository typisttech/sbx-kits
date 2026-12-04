# syntax=docker/dockerfile:1
FROM dhi.io/debian-base:trixie-dev AS build
COPY  files/ /out
RUN chown -R 0:0 /out

FROM scratch
COPY --from=build /out/ /
