# Contact Center Change Management

This repository contains the requirements and source reference artifacts for a Docker-based change-management application backed by local SQLite.

## Operations manager

Use the interactive manager:

```bash
chmod +x manage.sh
./manage.sh
```

It supports deployment, start/stop/restart, status, logs, shell access, dynamic host-port selection, backups, GitHub updates, and confirmation-gated deletion of application/data.

The script expects a future `compose.yaml`, `compose.yml`, or `docker-compose.yml`. Until the application and Compose file are added, repository and documentation operations remain available but Docker lifecycle commands will report that the Compose file is missing.

## Configuration

```bash
cp .env.example .env
```

Leave `APP_PORT` empty to select an available port from `APP_PORT_MIN`–`APP_PORT_MAX`. The selected port is written to `.env` and printed after startup. Persistent application data and backups are excluded from Git.

## Safety

Deletion operations require an exact confirmation phrase. Data deletion creates a backup first. The bootstrap administrator credential belongs in first-time setup only and must be changed at first login; it should never be committed to `.env`, source code, logs, or generated documents.
