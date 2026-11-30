#!/usr/bin/env bash
# Entry point for the Open WebUI Home Assistant app.
#
# Translates the app options in /data/options.json into the environment
# variables Open WebUI reads, then hands over to the upstream start script.
set -euo pipefail

readonly OPTIONS_FILE="${OPTIONS_FILE:-/data/options.json}"
readonly DATA_DIR="${DATA_DIR:-/app/backend/data}"
readonly BACKEND_DIR="${BACKEND_DIR:-/app/backend}"

log() {
    printf '[ha-app] %s\n' "$*"
}

# Upstream writes a generated secret key next to start.sh, which is inside
# the image and is lost on every update. Keep it in the mapped data folder
# so logins and encrypted settings survive updates and rebuilds.
export WEBUI_SECRET_KEY_FILE="${DATA_DIR}/.webui_secret_key"

if [[ -f "${OPTIONS_FILE}" ]]; then
    log_level="$(jq -r '.log_level // empty' "${OPTIONS_FILE}")"
    if [[ -n "${log_level}" ]]; then
        export GLOBAL_LOG_LEVEL="${log_level^^}"
        log "Log level: ${GLOBAL_LOG_LEVEL}"
    fi

    ollama_base_url="$(jq -r '.ollama_base_url // empty' "${OPTIONS_FILE}")"
    if [[ -n "${ollama_base_url}" ]]; then
        export OLLAMA_BASE_URL="${ollama_base_url}"
        log "Ollama URL: ${OLLAMA_BASE_URL}"
    fi

    # env_vars entries are applied last, so they override the options above.
    # Names and values are NUL-delimited so values may hold any character;
    # jq writes to a file first so a parse error stops the start.
    # Values are never logged: they often contain API keys.
    env_file="$(mktemp)"
    jq -j '.env_vars[]? | .name, "\u0000", (.value | tostring), "\u0000"' \
        "${OPTIONS_FILE}" > "${env_file}"
    while IFS= read -r -d '' name && IFS= read -r -d '' value; do
        if [[ ! "${name}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
            log "Skipping invalid environment variable name: ${name}"
            continue
        fi
        if [[ "${name}" =~ ^(DATA_DIR|PORT|HOST|WEBUI_SECRET_KEY_FILE)$ ]]; then
            log "Warning: overriding ${name} can break the app"
        fi
        export "${name}=${value}"
        log "Set environment variable ${name}"
    done < "${env_file}"
    rm -f "${env_file}"
else
    log "No options file at ${OPTIONS_FILE}; using upstream defaults"
fi

cd "${BACKEND_DIR}"
exec bash start.sh
