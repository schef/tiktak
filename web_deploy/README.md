# Tiktak deployment dashboard

Python service in Docker Compose. Public URL:
`https://pitfarcenim.scifidelityorchestra.com/tiktak-admin/`.
The public dashboard has no login and checks a CSRF token for deployment requests.
It fetches `main`, checks out the fetched commit in its own
checkout, imports with Godot 4.8, exports Web, and publishes versioned assets.
Only the root index is atomically replaced, so a failed build keeps the old game.
Old releases are retained so open browser tabs can finish loading their assets.
PWA manifests keep a stable `/tiktak/` app identity and launch URL across releases.
The root service worker checks for the current launch page online, caches versioned
assets, and falls back to cached content offline. Rebuild the updater container
when changing `service-worker.js` or publication logic.

## Install / rebuild

1. On the tested Linux Godot 4.8 development machine, run
   `python web_deploy/prepare_runtime.py`. This packages the installed engine,
   its shared libraries and the matching Web templates into ignored directories.
   The bundled loader isolates Godot's library versions from the Python image.
2. Copy this directory (including `runtime/` and `templates/`, excluding `.git`)
   to `/home/schef/projects/tiktak-updater` on `10.9.0.1`.
3. Create `data/`. Set `RUN_UID` / `RUN_GID` in `.env` if the host
   deployment-directory owner is not UID/GID 1000.
4. Run `docker compose up -d --build`.
5. Append `nginx-location.conf` to the existing proxy vhost configuration for
   `pitfarcenim.scifidelityorchestra.com`, then validate and reload nginx.
   Preserve the existing game and Four Vocals locations.

## Operation

Press **Update to latest**. The dashboard shows the deployed commit, last fetched
commit, build phase, failures, and the latest log. Only one update runs at once.
An interrupted build can be retried after a container restart.

`docker compose logs`, `docker compose restart`, and `docker compose down` manage
the service. State and logs live in `data/`; game releases live in the existing
`http_server_files/tiktak/releases/`. Stopping the updater does not stop the game.
The service has no Docker socket and runs as the hosting-directory owner.

The dashboard serves deployment status; it fetches the latest remote commit when
Update is pressed. Updating the game does not rebuild the updater container.
