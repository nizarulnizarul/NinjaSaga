# Private online testing (staging)

This configuration is intentionally **private**. It is designed for the owner and a small group of invited testers connected to the same Tailscale network. It is not a public multiplayer release.

## Important limitations

- The current server uses one fixed account/session configuration and a process-wide active-character selection. Character data is stored in one shared JSON file. Do not let multiple people play concurrently; one tester can affect another tester's character.
- The AMF gateway does not implement real user registration, per-player authentication, or session isolation. Do not expose port 8080 directly to the internet.
- The Caddy staging file only permits requests from the Tailscale address range (100.64.0.0/10) or localhost.
- This repository's README says game assets are not included, but the repository tree contains SWF files under `web/`. Only serve assets you have permission to distribute to the invited testers. The Docker image deliberately excludes `web/` and player-save files; assets and data are mounted separately.
- The legacy Flash client and its content may have separate licensing and security requirements. Keep the test group small and private.

## What the staging changes add

- Configurable `PORT`, `HOST`, `NINJASAGA_WEB_ROOT`, and `NINJASAGA_DATA_DIR`.
- A `GET /healthz` liveness endpoint.
- A Docker image that contains the Node server only.
- A Compose file that binds the Node port to host loopback only.
- A Caddy reverse proxy restricted to Tailscale clients.

## Host setup

Use a machine that can remain online during the test. Install Docker Engine with the Compose plugin, Caddy 2, and Tailscale. Join the host and each tester's device to the same Tailscale network. In the Tailscale admin console, invite only people who should be able to test.

Place the game asset folder in this repository's `web/` directory, preserving the structure expected by the server:

```
web/
  ninja_saga.swf
  cdn/
    swf/
      latest/
        swf/
          ...
```

Do not use this setup to publish assets unless you have the necessary rights.

Create the persistent data directory and start the service:

```sh
mkdir -p data
docker compose up -d --build
docker compose ps
docker compose logs -f ninjasaga
```

The app is bound to `127.0.0.1:8080` on the host. Confirm locally:

```sh
curl http://127.0.0.1:8080/healthz
```

The response should be JSON with `status: "ok"`. `assetsReady: true` indicates that `web/ninja_saga.swf` is present.

## Enable private HTTPS access

Find the host's Tailscale IPv4 address:

```sh
tailscale ip -4
```

Validate and start Caddy using the staging file:

```sh
caddy validate --config Caddyfile.staging
caddy run --config Caddyfile.staging
```

Caddy listens for the legacy hostnames over HTTPS. The allowlist rejects requests not arriving from Tailscale or localhost. Keep the host's firewall restrictive as well; do not publish the Node port.

## Configure each invited tester

Each tester must:

1. Install Tailscale and join the same private tailnet.
2. Add the following line to their hosts file, replacing `TAILSCALE_IP` with the staging host's Tailscale IPv4 address:

   ```text
   TAILSCALE_IP ninjasaga.cc cdn.ninjasaga.cc amf.ninjasaga.cc www.ninjasaga.cc
   ```

   On Windows, edit `C:\\Windows\\System32\\drivers\\etc\\hosts` as Administrator. On macOS/Linux, edit `/etc/hosts`.

3. Trust the Caddy local root certificate on that tester device. Export the Caddy root certificate from the host's Caddy data directory (usually under `pki/authorities/local/root.crt`) and share it privately with invited testers. Verify the fingerprint with the host owner before installing it. Never share the private key.
4. Open the Flash client using the URL below in the configured test environment:

   ```text
   https://cdn.ninjasaga.cc/ninja_saga.swf?fb_uid=1%26fb_name=Player%26time=0&nocache=1
   ```

   Increase `nocache` after replacing the main SWF so the client does not reuse an older cached copy.

If HTTPS fails, check that the tester is connected to Tailscale, the hosts entry points to the current Tailscale IP, and the Caddy root certificate is trusted.

## Before inviting more testers

Do not treat this as multiplayer-ready until the server has per-user accounts and authentication, request/session validation, per-player character storage, safe concurrent writes, rate limits, and a review of all admin/debug handlers. A single shared JSON save is suitable only for controlled single-player staging.
