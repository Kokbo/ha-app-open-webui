#!/usr/bin/env bash
# Adds a CHANGELOG.md entry after a Renovate PR that changed the app version
# has merged, so the Home Assistant update dialog shows what changed.
#
# Runs on pushes to main. The PR is found through the commit, so a Renovate
# PR merged by hand counts too. Nothing happens when:
#   - the commit does not come from a renovate/* branch;
#   - the commit did not change `version` in config.yaml;
#   - the PR already edited CHANGELOG.md, or the entry already exists.
#
# Required environment: GITHUB_REPOSITORY, COMMIT_SHA, GH_TOKEN.
# Optional: APP_DIR (default open_webui), PUSH (default true).
set -euo pipefail

readonly APP_DIR="${APP_DIR:-open_webui}"
readonly PUSH="${PUSH:-true}"
readonly CONFIG="${APP_DIR}/config.yaml"
readonly CHANGELOG="${APP_DIR}/CHANGELOG.md"
readonly DOCKERFILE="${APP_DIR}/Dockerfile"
readonly MAX_ATTEMPTS=3

: "${GITHUB_REPOSITORY:?}" "${COMMIT_SHA:?}"

read_version() {
    sed -nE 's/^version: "?([^"[:space:]]+)"?$/\1/p'
}

pr_number="$(gh api "repos/${GITHUB_REPOSITORY}/commits/${COMMIT_SHA}/pulls" \
    --jq '[.[] | select(.head.ref | startswith("renovate/"))][0].number // empty')"
if [[ -z "${pr_number}" ]]; then
    echo "Commit ${COMMIT_SHA} is not from a Renovate PR; nothing to do"
    exit 0
fi
echo "Commit ${COMMIT_SHA} comes from Renovate PR #${pr_number}"

pr_files="$(gh api --paginate "repos/${GITHUB_REPOSITORY}/pulls/${pr_number}/files" --jq '.[].filename')"
if grep -qxF "${CHANGELOG}" <<< "${pr_files}"; then
    echo "PR #${pr_number} already edited ${CHANGELOG}; nothing to do"
    exit 0
fi

new_version="$(git show "${COMMIT_SHA}:${CONFIG}" | read_version)"
old_version="$(git show "${COMMIT_SHA}^:${CONFIG}" | read_version)"
if [[ -z "${new_version}" || "${new_version}" == "${old_version}" ]]; then
    echo "PR #${pr_number} did not change the app version; nothing to do"
    exit 0
fi
echo "App version changed from ${old_version} to ${new_version}"

# Prints "yes" when the changelog already has an entry for the version.
has_entry() {
    if grep -qE "^## ${1//./\\.}([[:space:]]|$)" "${CHANGELOG}"; then
        echo yes
    else
        echo no
    fi
}

# Writes the entry for the current config.yaml version and commits it.
add_entry() {
    local version image_tag entry
    version="$(read_version < "${CONFIG}")"
    image_tag="$(sed -nE 's#^FROM ghcr\.io/open-webui/open-webui:(v[^@[:space:]]+)@.*#\1#p' "${DOCKERFILE}")"
    entry="## ${version}"$'\n\n'"- Open WebUI [${image_tag}](https://github.com/open-webui/open-webui/releases/tag/${image_tag})"
    entry+=" (#${pr_number})."
    # Insert the entry before the first existing "## " heading.
    awk -v entry="${entry}" '
        !done && /^## / { print entry; print ""; done = 1 }
        { print }
        END { if (!done) { print ""; print entry } }
    ' "${CHANGELOG}" > "${CHANGELOG}.new"
    mv "${CHANGELOG}.new" "${CHANGELOG}"
    git add "${CHANGELOG}"
    git commit --quiet --message "Add changelog entry for ${version}" \
        --message "Follows Renovate PR #${pr_number}."
}

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

for ((attempt = 1; attempt <= MAX_ATTEMPTS; attempt++)); do
    # Work on the newest main so the push is a fast-forward.
    git fetch --quiet origin main
    git checkout --quiet --detach origin/main
    current_version="$(read_version < "${CONFIG}")"
    entry_exists="$(has_entry "${current_version}")"
    if [[ "${entry_exists}" == "yes" ]]; then
        echo "Changelog already has an entry for ${current_version}; nothing to do"
        exit 0
    fi
    add_entry
    if [[ "${PUSH}" != "true" ]]; then
        echo "PUSH=${PUSH}; not pushing"
        git --no-pager show --stat HEAD
        exit 0
    fi
    if git push --quiet origin HEAD:main; then
        echo "Pushed changelog entry"
        exit 0
    fi
    echo "Push rejected (attempt ${attempt}/${MAX_ATTEMPTS}); retrying on the newest main"
done

echo "::error::Could not push the changelog entry after ${MAX_ATTEMPTS} attempts"
exit 1
