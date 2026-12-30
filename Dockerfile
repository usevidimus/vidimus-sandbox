# The released image has no shell, so the sandbox copies its binary next to one.
ARG VIDIMUS_IMAGE=ghcr.io/usevidimus/vidimus:0.0.1-rc.3
FROM ${VIDIMUS_IMAGE} AS vidimus

FROM alpine:3.22
COPY --from=vidimus /vidimus /usr/local/bin/vidimus
COPY start.sh /sandbox/start.sh
COPY policies /sandbox/policies
RUN adduser -D sandbox && mkdir -p /var/lib/sandbox && chown sandbox /var/lib/sandbox
USER sandbox
ENTRYPOINT ["/bin/sh", "/sandbox/start.sh"]
