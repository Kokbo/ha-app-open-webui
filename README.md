# Home Assistant App Repository: Open WebUI

[![CI][ci-badge]][ci-url]
[![App version][version-badge]](open_webui/CHANGELOG.md)
![Supports aarch64 Architecture][aarch64-shield]
![Supports amd64 Architecture][amd64-shield]

[![Open your Home Assistant instance and show the add app repository dialog with a specific repository URL pre-filled.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FKokbo%2Fha-app-open-webui)

A single-app Home Assistant repository that runs
[Open WebUI](https://github.com/open-webui/open-webui) as an HA app (called
add-ons before Home Assistant 2026.2): a self-hosted chat interface for
Ollama and OpenAI-compatible APIs.

## Apps in this repository

- **[Open WebUI](open_webui/)**: the chat interface. See
  [open_webui/DOCS.md](open_webui/DOCS.md) for setup and options.

## Installation

### As a remote repository (recommended)

1. Click the button above, or in Home Assistant go to **Settings → Apps → App
   store**, three-dot menu → **Repositories**.
2. Add `https://github.com/Kokbo/ha-app-open-webui`.
3. The **Open WebUI** app appears in the store list. Open it and click
   **Install**.

### As a local repository

1. Copy or clone this entire repository into `/addons/` on the HA host so the
   layout is `/addons/ha-app-open-webui/open_webui/...`.
2. **Settings → Apps → App store**, three-dot menu → **Check for
   updates**. The app shows up under "Local apps".

## Updates

The app extends the official `ghcr.io/open-webui/open-webui` image, pinned by
tag and digest in [`open_webui/Dockerfile`](open_webui/Dockerfile), and Home
Assistant builds it on your device. The app version in
[`open_webui/config.yaml`](open_webui/config.yaml) equals the Open WebUI
release, so an update in Home Assistant is an update of Open WebUI.

New Open WebUI releases are picked up by Renovate once they are three days
old. CI builds and starts the image for every update; patch releases then
merge automatically, while minor releases wait for review. A workflow adds
the changelog entry after each update.

## Differences from lindehoff/addon-open-webui

Compared with
[lindehoff/addon-open-webui](https://github.com/lindehoff/addon-open-webui),
this app:

- keeps the secret key in the data folder, so logins survive updates;
- never writes option values (API keys) to the log;
- runs on the internal app network instead of the host network;
- uses cold backups and excludes model caches from backups;
- uses the current Supervisor config (`app_config` mapping, no
  `build.yaml`).

It does not support Ingress;
[the documentation](open_webui/DOCS.md#why-there-is-no-sidebar-panel-ingress)
explains why.

[ci-badge]: https://github.com/Kokbo/ha-app-open-webui/actions/workflows/ci.yml/badge.svg
[ci-url]: https://github.com/Kokbo/ha-app-open-webui/actions/workflows/ci.yml
[version-badge]: https://img.shields.io/badge/dynamic/yaml?url=https%3A%2F%2Fraw.githubusercontent.com%2FKokbo%2Fha-app-open-webui%2Fmain%2Fopen_webui%2Fconfig.yaml&query=%24.version&label=app
[aarch64-shield]: https://img.shields.io/badge/aarch64-yes-green.svg
[amd64-shield]: https://img.shields.io/badge/amd64-yes-green.svg
