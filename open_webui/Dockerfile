# Open WebUI publishes multi-arch images (amd64, arm64), so the app extends
# the official image instead of rebuilding it. The tag and the index digest
# move together; keep the tag equal to `version` in config.yaml.
FROM ghcr.io/open-webui/open-webui:v0.13.5@sha256:e0dc5a8bf5c71cadf339d1e7b9408b357da75fb2854f82cad57a1609fadf2a22

COPY --chmod=0755 run.sh /usr/local/bin/ha-run.sh

# The upstream HEALTHCHECK, WORKDIR and environment are inherited unchanged.
CMD ["/usr/local/bin/ha-run.sh"]
