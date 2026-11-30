# Open WebUI publishes multi-arch images (amd64, arm64), so the app extends
# the official image instead of rebuilding it. The tag and the index digest
# move together; keep the tag equal to `version` in config.yaml.
FROM ghcr.io/open-webui/open-webui:v0.13.4@sha256:d5168bfbc28609eff5bea1b438dd864cf64d185cf6582c02244865e18385b901

COPY --chmod=0755 run.sh /usr/local/bin/ha-run.sh

# The upstream HEALTHCHECK, WORKDIR and environment are inherited unchanged.
CMD ["/usr/local/bin/ha-run.sh"]
