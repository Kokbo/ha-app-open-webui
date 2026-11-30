# Security policy

## Reporting a vulnerability

Please report security problems privately through
[GitHub private vulnerability reporting](https://github.com/Kokbo/ha-app-open-webui/security/advisories/new)
rather than in a public issue.

## Scope

This repository packages Open WebUI as a Home Assistant app: the Dockerfile,
the start script, the app configuration and the CI workflows. Problems in
those are in scope.

Vulnerabilities in Open WebUI itself belong upstream; report them through
[Open WebUI's private vulnerability reporting](https://github.com/open-webui/open-webui/security/advisories/new).
Once upstream ships a fix, this app picks it up through its regular Open WebUI
updates.

## Supported versions

Only the latest app version is supported.
