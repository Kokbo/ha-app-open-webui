# Open WebUI

[Open WebUI](https://github.com/open-webui/open-webui) is a self-hosted chat
interface for large language models. It works with Ollama and with any
OpenAI-compatible API.

This app runs the official Open WebUI container image unchanged. Its version
number is the Open WebUI release it ships, so app version `0.13.4` is
Open WebUI `v0.13.4`.

## Installation

1. Add this repository to Home Assistant: **Settings** > **Apps** >
   **App store** > menu (⋮) > **Repositories**, then add
   `https://github.com/Kokbo/ha-app-open-webui`.
2. Install **Open WebUI** and start it.
3. Select **Open Web UI**. The first account you create becomes the
   administrator.

The first start takes a few minutes. Home Assistant builds the app on your
device from the official image, which is several gigabytes, and Open WebUI
then downloads its embedding model.

## Configuration

### Option: `log_level`

How much Open WebUI writes to the app log: `debug`, `info` (default),
`warning`, `error` or `critical`.

### Option: `ollama_base_url`

Address of your Ollama server, for example `http://192.168.1.10:11434`.
Leave it empty to set up connections in Open WebUI under
**Admin Panel** > **Settings** > **Connections**.

This option sets `OLLAMA_BASE_URL`, which Open WebUI only reads until the
connection is saved in its own settings. After that, change it in
Open WebUI.

### Option: `env_vars`

Any other Open WebUI
[environment variable](https://docs.openwebui.com/getting-started/env-configuration),
as name/value pairs:

```yaml
env_vars:
  - name: OPENAI_API_KEY
    value: sk-...
  - name: ENABLE_SIGNUP
    value: "false"
```

These are applied after the options above and override them. Names are
written to the log; values are not.

Many Open WebUI settings are **PersistentConfig**: the environment variable
only seeds the value on first start, after which Open WebUI keeps its own
copy in the database. Change those in the Open WebUI admin panel instead.
The upstream documentation marks them as such.

Avoid overriding `DATA_DIR`, `PORT`, `HOST` or `WEBUI_SECRET_KEY_FILE`; the
app depends on their defaults.

## Network

Open WebUI listens on port `8080`. To use a different port on your Home
Assistant host, change it under the app's **Configuration** > **Network**.

The app runs on the internal app network, not on the host network. To reach
an Ollama server running on the same machine, use the host's LAN address
rather than `localhost`.

## Data and backups

Everything Open WebUI stores (its SQLite database, uploads, vector store and
model cache) is kept in the app's configuration folder,
`/addon_configs/<id>_open_webui` on the host. You can reach it with the
Samba or SSH apps.

The secret key that signs logins is kept in the same folder as
`.webui_secret_key`, so you stay signed in across updates. To set your own
key instead, add `WEBUI_SECRET_KEY` under `env_vars`.

Backups stop the app while they run (cold backup), because SQLite and the
vector store cannot be copied safely while in use. The downloaded embedding,
Whisper and tiktoken models are left out of backups; Open WebUI downloads
them again when needed.

## Why there is no sidebar panel (Ingress)

Home Assistant shows app panels in the sidebar through Ingress, which serves
the app under a path such as `/api/hassio_ingress/<token>/`. Open WebUI only
works at the root of a site (`/`): its frontend hard-codes root paths for
its API, its assets and its page routing. Upstream has declined to support
sub-paths, so Ingress would mean maintaining a patched copy of the frontend
for every release.

To open Open WebUI from Home Assistant, use **Open Web UI** on the app page,
or add a **Webpage** dashboard that points to
`http://<home-assistant-host>:8080`. If you open Home Assistant over HTTPS,
the browser blocks an embedded `http://` page; put Open WebUI behind the
same HTTPS reverse proxy, or open it in its own tab.

## Moving from lindehoff/addon-open-webui

This app keeps its data in the same layout, so you can copy it over:

1. Stop both apps.
2. Copy the contents of `/addon_configs/<id>_open-webui` into
   `/addon_configs/<id>_open_webui`.
3. Start this app. Remove `port` from your settings; use the **Network**
   section instead. `env_vars` entries carry over unchanged.

The old app kept its secret key inside the container, so you need to sign in
once after the move.

## Support

- [Open WebUI documentation](https://docs.openwebui.com/)
- [App issues](https://github.com/Kokbo/ha-app-open-webui/issues)
