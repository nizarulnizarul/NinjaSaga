# Deploy NinjaSaga on GRIV cPanel Node.js Hosting

This guide targets GRIV plans that include **Node.js 22 / CloudLinux Passenger**: Expert, Starter, Medium, and Advance. Student and Competent do not list Node.js support. Confirm the active service package in My GRIV CLOUD before proceeding.

This is a small, restricted test deployment. It is not a public multiplayer release.

## Compatibility and important limits

- GRIV runs Node.js applications through cPanel Application Manager / CloudLinux Passenger. This is not a VPS: do not use Docker, Caddy daemons, root commands, or assume you can run arbitrary background workers.
- The current game server has a single shared account/session and a process-wide active-character selection. Multiple concurrent players can overwrite one another's state. Use one tester at a time until per-player accounts, authentication, session isolation, and separate persistence are implemented.
- Shared hosting CPU and RAM are account limits shared with your other websites. The game contains thousands of static assets and can be I/O-heavy. Begin with a single tester and watch resource usage.
- The client configuration documented in the main README uses `ninjasaga.cc`, `cdn.ninjasaga.cc`, and `amf.ninjasaga.cc`. For public access, you need a domain you control and must verify/reconfigure the Flash client's endpoints and cross-domain policy to use your own hostnames. Do not assume uploading the server alone makes the original hard-coded hostnames point to your account.
- Only deploy/serve game files that you have the right to use and distribute to your invited testers.

## Repository layout

Keep the original relative layout. Clone/upload the repository in a directory outside `public_html`, for example:

```
~/NinjaSaga/
  server/
    index.js
    passenger.js
    package.json
    amf.js
    chardata.js
    ...
  web/
    ninja_saga.swf
    crossdomain.xml
    cdn/swf/latest/...
```

The app serves static files from `web/` and AMF POST requests from the same Node process.

## Create the cPanel Node.js application

1. Open **cPanel → Setup Node.js App** (sometimes named **Application Manager**).
2. Create an application and select **Node.js 22**.
3. Set the application mode to **Production**.
4. Set the application root to the repository's `server` directory (for example, `NinjaSaga/server`).
5. Set the startup file to `passenger.js`.
6. Map the application to a dedicated subdomain you control, such as `game.example.com`, at the root path `/`.
7. Create the application.

The included `server/package.json` uses only Node.js built-in modules, so there are no third-party npm packages to install. If cPanel shows a Run NPM Install action, it is safe to run.

## Environment variables

In the Node.js application's environment-variable settings, add:

| Name | Value |
|---|---|
| `HOST` | `0.0.0.0` |
| `NINJASAGA_DATA_DIR` | Absolute path to a private writable directory outside `public_html`, e.g. `/home/CPANEL_USER/ninjasaga-data` |
| `NINJASAGA_WEB_ROOT` | Absolute path to the repository's `web` directory, e.g. `/home/CPANEL_USER/NinjaSaga/web` |
| `MAX_AMF_BODY_BYTES` | `8388608` |

Passenger supplies the application port through `PORT`; do not hard-code a port in cPanel. Replace `CPANEL_USER` with the account's actual home-directory name. Create the data directory first and ensure the cPanel account user can write to it. Do not put player saves under `public_html`.

After setting variables, save the app configuration and use **Restart** in cPanel.

## Test the application

Visit:

```text
https://game.example.com/healthz
```

Expected response resembles:

```json
{"status":"ok","assetsReady":true}
```

If `assetsReady` is false, check that `NINJASAGA_WEB_ROOT` points to the directory containing `ninja_saga.swf`.

Then test a static asset URL and inspect the application log. Confirm that the host/domain and client endpoint configuration agree before attempting a Flash login.

## Domain routing blocker to resolve before inviting testers

The original README describes three legacy hostnames: `ninjasaga.cc`, `cdn.ninjasaga.cc`, and `amf.ninjasaga.cc`. On shared hosting, do not assume all three can be mapped to a single Passenger application automatically. Ask GRIV support whether one Node.js application can be reached through multiple subdomains/aliases on your plan. If not, the client endpoints need a supported rewrite/proxy arrangement or a client-side configuration change to a domain you own.

The repository's `web/crossdomain.xml` currently allows cross-domain access broadly. Restrict it to the hostnames you control before wider testing.

## Testing boundary

Keep the app accessible only to people you trust, and do not publish the endpoint broadly. There is currently no robust per-user authentication or request/session authorization in the AMF server. Do not accept real credentials, personal data, or payments through this build.
