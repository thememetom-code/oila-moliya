# Running the finance app on the server

The finance app runs on the same Contabo server as ENERSI and the other apps, kept apart:

| | |
| --- | --- |
| Address | https://pul.en-ersi.uz |
| Files and settings | `/srv/oila-moliya` (`.env` holds the passwords, made on the server) |
| Docker project | `oila-moliya`: `db` (PostgreSQL 16, no open port) and `server` (Serverpod) |
| Server port | `127.0.0.1:APP_PORT` only (default 8095); nginx sends pul.en-ersi.uz there |
| Install file | `/srv/oila-moliya/download`, served at https://pul.en-ersi.uz/yuklab-olish/oila-moliyasi.apk |
| Telegram Mini App | `/srv/oila-moliya/miniapp/v<run>` with `current` pointing at the live build, mounted read-only into the server and served by it at https://pul.en-ersi.uz/ilova/ |

## GitHub settings (Settings → Secrets and variables → Actions)

| Secret | What |
| --- | --- |
| `SERVER_HOST` | The server's IP address |
| `SERVER_USER` | Usually `root` |
| `SERVER_SSH_KEY` | Private half of a key whose public half is in that user's authorized_keys |
| `ANDROID_KEY_PASSWORD` | The signing key's password, made up and kept by the owner |
| `TELEGRAM_BOT_TOKEN` | The Telegram bot's token from BotFather. `release-server` writes it into `.env` without printing it, and makes `TELEGRAM_WEBHOOK_SECRET` on the server once |

## Jobs (all run by hand, from the Actions tab)

1. `server-check`: read-only look at the server (memory, disk, ports, nginx, certbot, Docker, backup script, DNS).
2. `server-setup`: writes `/srv/oila-moliya/.env`, adds the nginx site for pul.en-ersi.uz and its
   Let's Encrypt certificate. Stops without changing anything if the port is taken, DNS is not
   pointing at the server, or certbot has no account yet.
3. `release-server`: builds the server image, copies it to the server and starts it. Roll back by
   running it with an earlier `image_tag`.
   `build-miniapp`: builds the Telegram Mini App (the app's web build) and, with "publish" ticked,
   puts it in `/srv/oila-moliya/miniapp` and switches `current` to it. Run after `release-server`
   0.23.0 or later. Roll back: `ln -sfn v<earlier run> current` in that folder (three are kept).
4. `make-signing-key`: one time only. Makes the Android signing key with `ANDROID_KEY_PASSWORD`
   and stores it only on the server, in `/srv/oila-moliya/signing` (root only). The repository is
   public, so the key is never committed, uploaded as a download or printed. The owner keeps a
   copy of the key file off the server: without this key and its password, updates cannot be
   installed over the app.
5. `build-apk`: fetches the key from the server, builds the signed install file and removes the
   key again; with "publish" the install file is put on the server.

The repository is public, so job logs are public too: the jobs print only yes/no answers and
sizes, never addresses, settings or other apps' details.

## Backups

The database is meant to join the server's nightly database backup and the offsite copy.
How that backup finds databases is checked with `server-check` before this is wired up.
