#!/usr/bin/env bash
# Rikkei LMS - workspace setup for course-service
# Usage: bash setup-workspace.sh
set -Eeuo pipefail

APP_USER="rikkeilms"
APP_GROUP="rikkeilms"
APP_DIR="/opt/rikkei/course-service"

# Use sudo only for operations that require administrative privileges.
if [[ "${EUID}" -eq 0 ]]; then
    RUN_AS_ADMIN=()
else
    if ! command -v sudo >/dev/null 2>&1; then
        echo "ERROR: sudo is required to create the user and /opt directory." >&2
        exit 1
    fi
    RUN_AS_ADMIN=(sudo)
fi

# Create the service account and its matching primary group if needed.
if ! id "${APP_USER}" >/dev/null 2>&1; then
    echo "[1/4] Creating user: ${APP_USER}"
    "${RUN_AS_ADMIN[@]}" useradd --create-home --user-group --shell /bin/bash "${APP_USER}"
else
    echo "[1/4] User ${APP_USER} already exists"
fi

# The assignment expects the owner AND group name to be rikkeilms.
if ! getent group "${APP_GROUP}" >/dev/null 2>&1; then
    echo "[2/4] Creating group: ${APP_GROUP}"
    "${RUN_AS_ADMIN[@]}" groupadd "${APP_GROUP}"
else
    echo "[2/4] Group ${APP_GROUP} already exists"
fi

if [[ "$(id -gn "${APP_USER}")" != "${APP_GROUP}" ]]; then
    echo "[2/4] Setting primary group for ${APP_USER} to ${APP_GROUP}"
    "${RUN_AS_ADMIN[@]}" usermod -g "${APP_GROUP}" "${APP_USER}"
fi

# Create an isolated workspace, then set owner/group and permissions.
echo "[3/4] Creating ${APP_DIR}"
"${RUN_AS_ADMIN[@]}" mkdir -p "${APP_DIR}"
"${RUN_AS_ADMIN[@]}" chown "${APP_USER}:${APP_GROUP}" "${APP_DIR}"
"${RUN_AS_ADMIN[@]}" chmod 755 "${APP_DIR}"

echo "[4/4] Verifying workspace ownership and permissions"
ls -ld "${APP_DIR}"

# Fail loudly if the required state was not achieved.
actual_owner="$(stat -c '%U' "${APP_DIR}")"
actual_group="$(stat -c '%G' "${APP_DIR}")"
actual_mode="$(stat -c '%a' "${APP_DIR}")"
if [[ "${actual_owner}" != "${APP_USER}" || "${actual_group}" != "${APP_GROUP}" || "${actual_mode}" != "755" ]]; then
    echo "ERROR: Workspace permissions do not match the requirements." >&2
    exit 1
fi

echo "SUCCESS: Rikkei LMS workspace is ready."
