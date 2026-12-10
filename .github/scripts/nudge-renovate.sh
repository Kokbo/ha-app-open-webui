#!/usr/bin/env bash
# Asks the Mend-hosted Renovate app to run on this repository by ticking the
# "run again" checkbox on its Dependency Dashboard issue.
#
# Mend decides how often it processes a repository; for this one that has
# been as rarely as weekly. Renovate only opens, updates and automerges PRs
# when it runs, so without a nudge an Open WebUI release can sit for days.
#
# Required environment: GITHUB_REPOSITORY, GH_TOKEN.
# Optional: DRY_RUN (default false).
set -euo pipefail

readonly DRY_RUN="${DRY_RUN:-false}"
readonly UNCHECKED='- [ ] <!-- manual job -->'
readonly CHECKED='- [x] <!-- manual job -->'

: "${GITHUB_REPOSITORY:?}"

issue="$(gh issue list --repo "${GITHUB_REPOSITORY}" --state open --author "app/renovate" \
    --search "Dependency Dashboard in:title" --json number,title \
    --jq '[.[] | select(.title == "Dependency Dashboard")][0].number // empty')"
if [[ -z "${issue}" ]]; then
    echo "::warning::No open Renovate Dependency Dashboard issue found; nothing to nudge"
    exit 0
fi

body_file="$(mktemp)"
trap 'rm -f "${body_file}" "${body_file}.new"' EXIT
gh issue view "${issue}" --repo "${GITHUB_REPOSITORY}" --json body --jq .body > "${body_file}"

if grep -qF -- "${CHECKED}" "${body_file}"; then
    echo "A Renovate run is already requested on #${issue}; nothing to do"
    exit 0
fi
if ! grep -qF -- "${UNCHECKED}" "${body_file}"; then
    echo "::warning::Dashboard #${issue} has no manual-run checkbox; is dependencyDashboard enabled?"
    exit 0
fi

# Tick only the first occurrence of the checkbox line.
awk -v from="${UNCHECKED}" -v to="${CHECKED}" '
    !done && index($0, from) == 1 { $0 = to substr($0, length(from) + 1); done = 1 }
    { print }
' "${body_file}" > "${body_file}.new"

if [[ "${DRY_RUN}" == "true" ]]; then
    echo "DRY_RUN=true; would tick the run-again checkbox on #${issue}:"
    diff "${body_file}" "${body_file}.new" || true
    exit 0
fi

gh issue edit "${issue}" --repo "${GITHUB_REPOSITORY}" --body-file "${body_file}.new" > /dev/null
echo "Requested a Renovate run on #${issue}"
