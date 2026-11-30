#!/usr/bin/env bash
# Fails unless the app version in config.yaml matches the Open WebUI image
# tag in the Dockerfile. An app-only release may add a suffix: 0.13.4-1.
set -euo pipefail

readonly APP_DIR="${1:-open_webui}"

image_tag="$(sed -nE 's#^FROM ghcr\.io/open-webui/open-webui:v([^@[:space:]]+)@sha256:[0-9a-f]{64}$#\1#p' \
    "${APP_DIR}/Dockerfile")"
app_version="$(sed -nE 's/^version: "?([^"[:space:]]+)"?$/\1/p' "${APP_DIR}/config.yaml")"

if [[ -z "${image_tag}" ]]; then
    echo "::error file=${APP_DIR}/Dockerfile::No FROM line pinned as ghcr.io/open-webui/open-webui:v<version>@sha256:<digest>"
    exit 1
fi
if [[ -z "${app_version}" ]]; then
    echo "::error file=${APP_DIR}/config.yaml::No version found"
    exit 1
fi

if [[ "${app_version}" == "${image_tag}" || "${app_version}" =~ ^${image_tag//./\\.}-[0-9]+$ ]]; then
    echo "App version ${app_version} matches Open WebUI v${image_tag}"
else
    echo "::error file=${APP_DIR}/config.yaml::App version ${app_version} does not match Open WebUI v${image_tag}"
    exit 1
fi

if ! grep -qE "^## ${app_version//./\\.}([[:space:]]|$)" "${APP_DIR}/CHANGELOG.md"; then
    echo "::warning file=${APP_DIR}/CHANGELOG.md::No changelog entry for ${app_version} yet"
fi
