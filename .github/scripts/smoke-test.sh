#!/usr/bin/env bash
# Starts the built app image the way Supervisor does (options file in /data,
# data folder mapped to /app/backend/data) and checks that:
#   - Open WebUI becomes healthy and serves its frontend;
#   - options turn into environment variables without logging values;
#   - the secret key is written to the data folder and survives a new
#     container, as it does across app updates.
set -euo pipefail

readonly IMAGE="${1:?usage: smoke-test.sh <image>}"
readonly NAME="open-webui-smoke"
readonly PORT=18080
readonly HEALTH_TIMEOUT=900

work="$(mktemp -d)"
secret_value="smoke-test-secret-${RANDOM}${RANDOM}"
mkdir -p "${work}/options" "${work}/data"
cat > "${work}/options/options.json" <<EOF
{
  "log_level": "info",
  "env_vars": [
    {"name": "SMOKE_TEST_SECRET", "value": "${secret_value}"},
    {"name": "ENABLE_SIGNUP", "value": "false"}
  ]
}
EOF

cleanup() {
    docker rm --force "${NAME}" > /dev/null 2>&1 || true
    sudo rm -rf "${work}"
}
trap cleanup EXIT

start() {
    docker run --detach --name "${NAME}" \
        --publish "127.0.0.1:${PORT}:8080" \
        --volume "${work}/options:/data:ro" \
        --volume "${work}/data:/app/backend/data" \
        "${IMAGE}" > /dev/null
}

wait_healthy() {
    local deadline=$((SECONDS + HEALTH_TIMEOUT))
    until curl --silent --fail "http://127.0.0.1:${PORT}/health" | grep -q '"status":true'; do
        running="$(docker inspect --format '{{.State.Running}}' "${NAME}")"
        if [[ "${running}" != "true" ]]; then
            echo "::error::Container exited before becoming healthy"
            docker logs "${NAME}" 2>&1 | tail -n 100
            exit 1
        fi
        if ((SECONDS > deadline)); then
            echo "::error::Not healthy after ${HEALTH_TIMEOUT}s"
            docker logs "${NAME}" 2>&1 | tail -n 100
            exit 1
        fi
        sleep 5
    done
}

read_key() {
    docker exec "${NAME}" cat /app/backend/data/.webui_secret_key
}

# Supervisor's watchdog restarts a container that Docker marks unhealthy, so
# the health check needs a start period long enough for slow hardware.
# `json` prints the raw nanoseconds; the plain template would print "10m0s".
start_period_ns="$(docker image inspect --format '{{json .Config.Healthcheck.StartPeriod}}' "${IMAGE}")"
if [[ ! "${start_period_ns}" =~ ^[0-9]+$ ]] || ((start_period_ns < 300 * 1000000000)); then
    echo "::error::HEALTHCHECK start period is ${start_period_ns}ns; it must be at least 5 minutes"
    exit 1
fi
echo "HEALTHCHECK start period: $((start_period_ns / 1000000000))s"

echo "Starting ${IMAGE}"
start
wait_healthy
echo "Healthy after ${SECONDS}s"

# The app answering is not enough: Docker's own health check must pass too,
# because that is what Supervisor's watchdog acts on.
deadline=$((SECONDS + 120))
while true; do
    health="$(docker inspect --format '{{.State.Health.Status}}' "${NAME}")"
    [[ "${health}" == "healthy" ]] && break
    if ((SECONDS > deadline)); then
        echo "::error::Docker health status did not become healthy"
        docker inspect --format '{{json .State.Health}}' "${NAME}"
        exit 1
    fi
    sleep 5
done
echo "Docker health status: healthy"

logs="$(docker logs "${NAME}" 2>&1)"
for expected in "Log level: INFO" "Set environment variable SMOKE_TEST_SECRET" "Set environment variable ENABLE_SIGNUP"; do
    if ! grep -qF "${expected}" <<< "${logs}"; then
        echo "::error::Log is missing: ${expected}"
        exit 1
    fi
done
if grep -qF "${secret_value}" <<< "${logs}"; then
    echo "::error::An env_vars value was written to the log"
    exit 1
fi
# `docker exec printenv` would show the image environment, not what run.sh
# exported, so read the environment of PID 1 (uvicorn, after the exec chain).
process_env="$(docker exec "${NAME}" cat /proc/1/environ | tr '\0' '\n')"
if ! grep -qxF "SMOKE_TEST_SECRET=${secret_value}" <<< "${process_env}"; then
    echo "::error::env_vars value did not reach the Open WebUI process"
    exit 1
fi
echo "Options applied; values not logged"

if ! curl --silent --fail "http://127.0.0.1:${PORT}/" | grep -q "<title>Open WebUI</title>"; then
    echo "::error::Frontend not served at /"
    exit 1
fi
echo "Frontend served"

first_key="$(read_key)"
if [[ -z "${first_key}" ]]; then
    echo "::error::No secret key in the data folder"
    exit 1
fi

echo "Recreating the container to check the secret key persists"
docker rm --force "${NAME}" > /dev/null
start
wait_healthy
second_key="$(read_key)"
if [[ "${second_key}" != "${first_key}" ]]; then
    echo "::error::Secret key changed after recreating the container"
    exit 1
fi
echo "Secret key persisted"
