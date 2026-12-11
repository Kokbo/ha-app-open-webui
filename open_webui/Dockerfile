# Open WebUI publishes multi-arch images (amd64, arm64), so the app extends
# the official image instead of rebuilding it. The tag and the index digest
# move together; keep the tag equal to `version` in config.yaml.
FROM ghcr.io/open-webui/open-webui:v0.14.0@sha256:91698f9fdb11b70a07db780f95a1d4dd06ffdfa36a0830424bb0ff4312e12c10

COPY --chmod=0755 run.sh /usr/local/bin/ha-run.sh

# Same check as upstream, plus a start period. Upstream has none, so on slow
# hardware (Open WebUI needs about 90 s to listen on a CM4) the container is
# marked unhealthy before it has started, and Supervisor's watchdog restarts
# it in a loop. Failures during the start period do not count; the first
# start after an update also runs database migrations and model downloads.
HEALTHCHECK --interval=30s --timeout=10s --start-period=10m --retries=3 \
    CMD ["/bin/sh", "-c", "curl --silent --fail \"http://localhost:${PORT:-8080}/health\" | jq -ne 'input.status == true' || exit 1"]

# The upstream WORKDIR and environment are inherited unchanged.
CMD ["/usr/local/bin/ha-run.sh"]
