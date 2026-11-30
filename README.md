# Open WebUI for Home Assistant

A Home Assistant app repository with one app:
[Open WebUI](open_webui/), a self-hosted chat interface for Ollama and
OpenAI-compatible APIs.

## Install

In Home Assistant, go to **Settings** > **Apps** > **App store** > menu (⋮) >
**Repositories** and add:

```text
https://github.com/Kokbo/ha-app-open-webui
```

Then install **Open WebUI**. Setup and options are in the app's
[documentation](open_webui/DOCS.md).

## How it works

The app extends the official `ghcr.io/open-webui/open-webui` image, pinned by
tag and digest in [`open_webui/Dockerfile`](open_webui/Dockerfile). Home
Assistant builds it locally on your device. The app version in
[`open_webui/config.yaml`](open_webui/config.yaml) equals the Open WebUI
release, so an update in Home Assistant is an update of Open WebUI.

Compared with [lindehoff/addon-open-webui](https://github.com/lindehoff/addon-open-webui),
this app:

- keeps the secret key in the data folder, so logins survive updates;
- never writes option values (API keys) to the log;
- runs on the internal app network instead of the host network;
- adds a health watchdog, cold backups and excludes model caches from
  backups;
- uses the current Supervisor config (`app_config` mapping, no
  `build.yaml`).

It does not support Ingress; [the documentation](open_webui/DOCS.md#why-there-is-no-sidebar-panel-ingress)
explains why.
