#!/usr/bin/env bash
# Publishes a GitHub release for the app version in config.yaml, tagged
# v<version> on the checked-out commit, unless that release or tag exists.
#
# The notes are the version's CHANGELOG.md entry plus a link to the
# Open WebUI release the app ships. Home Assistant does not use releases;
# they give watchers a notification and every app version a fixed tag.
#
# Required environment: GITHUB_REPOSITORY, GH_TOKEN.
# Optional: APP_DIR (default open_webui), DRY_RUN (default false).
set -euo pipefail

readonly APP_DIR="${APP_DIR:-open_webui}"
readonly DRY_RUN="${DRY_RUN:-false}"
readonly CONFIG="${APP_DIR}/config.yaml"
readonly CHANGELOG="${APP_DIR}/CHANGELOG.md"
readonly DOCKERFILE="${APP_DIR}/Dockerfile"

: "${GITHUB_REPOSITORY:?}"

version="$(sed -nE 's/^version: "?([^"[:space:]]+)"?$/\1/p' "${CONFIG}")"
if [[ -z "${version}" ]]; then
    echo "::error file=${CONFIG}::No version found"
    exit 1
fi
readonly tag="v${version}"
target="$(git rev-parse HEAD)"

remote_tag="$(git ls-remote --tags origin "refs/tags/${tag}")"
if [[ -n "${remote_tag}" ]]; then
    echo "Tag ${tag} already exists; nothing to do"
    exit 0
fi
existing="$(gh release list --repo "${GITHUB_REPOSITORY}" --limit 100 \
    --json tagName --jq ".[] | select(.tagName == \"${tag}\") | .tagName")"
if [[ -n "${existing}" ]]; then
    echo "Release ${tag} already exists; nothing to do"
    exit 0
fi

upstream_tag="$(sed -nE 's#^FROM ghcr\.io/open-webui/open-webui:(v[^@[:space:]]+)@.*#\1#p' "${DOCKERFILE}")"

# The changelog section for this version: from its "## " heading up to,
# but not including, the next one.
entry="$(awk -v heading="## ${version}" '
    $0 == heading { found = 1; next }
    found && /^## / { exit }
    found { print }
' "${CHANGELOG}" | sed -e '/./,$!d')"

notes="$(mktemp)"
{
    if [[ -n "${entry}" ]]; then
        printf '%s\n' "${entry}"
    else
        echo "::warning file=${CHANGELOG}::No changelog entry for ${version}" >&2
        echo "No changelog entry for this version."
    fi
    if [[ -n "${upstream_tag}" ]]; then
        printf '\nShips Open WebUI %s. Upstream release notes: https://github.com/open-webui/open-webui/releases/tag/%s\n' \
            "${upstream_tag}" "${upstream_tag}"
    fi
} > "${notes}"

echo "Creating release ${tag} on ${target}"
cat "${notes}"
if [[ "${DRY_RUN}" == "true" ]]; then
    echo "DRY_RUN=true; not creating the release"
    exit 0
fi

gh release create "${tag}" \
    --repo "${GITHUB_REPOSITORY}" \
    --target "${target}" \
    --title "${version}" \
    --notes-file "${notes}" \
    --latest
rm -f "${notes}"
