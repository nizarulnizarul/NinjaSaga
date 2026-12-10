# Deploy NinjaSaga on GRIV cPanel Node.js Hosting

This guide targets GRIV plans that include **Node.js 24 / CloudLinux Passenger**: Expert, Starter, Medium, and Advance. Student and Competent do not list Node.js support. Confirm the active service package in My GRIV CLOUD before proceeding.

This is a small, restricted test deployment. It is not a public multiplayer release.

## Compatibility and important limits

- GRIV runs Node.js applications through cPanel Application Manager / CloudLinux Passenger. This is not a VPS: do not use Docker, Caddy daemons, root commands, or assume you can run arbitrary background workers.
- The current game server has a single shared account/session and a process-wide active-character selection. Multiple concurrent players can overwrite one another's state. Use one tester at a time until per-player accounts, authentication, session isolation, and separate persistence are implemented.
- Shared hosting CPU and RAM are account limits shared with your other websites. The game contains thousands of static assets and can be I/O-heavy. Begin with a single tester and watch resource usage.
- The README documents three legacy client hostnames: `ninjasaga.cc`, `cdn.ninjasaga.cc`, and `amf.ninjasaga.cc`. Your supplied hostname `ninja.riekiecdr.my.id` is a different domain and cannot receive traffic addressed to those names merely by mapping it in cPanel. The game client must either be modified so its static/CDN and AMF service URLs use your new hostname, or those old hostnames must be controlled by you and routed correctly. Do not assume cPanel's single application mapping changes hard-coded URLs inside the Flash client. Starter does not include a domain; GRIV sells domain registration separately. You can use a domain you already own and create a dedicated subdomain for the app. Before the game client can log in, all three service hostnames must reach this same Node application, or the compiled Flash client must be reconfigured for your chosen hostname. A single Passenger application URL does not automatically guarantee that three unrelated hostnames will route to it. Confirm this with GRIV support before committing to a domain or DNS changes. The current `web/crossdomain.xml` is permissive (`domain="*"`); restrict it to the actual tester/client origins once the final hostnames are decided.
- Only deploy/serve game files that you have the right to use and distribute to your invited testers.

## Install files for the cPanel app already created

The supplied cPanel screenshots show that the Passenger application already exists:

- Home directory: `/home/riekiecd`
- Passenger application root: `/home/riekiecd/server`
- Passenger startup file: `app.js`
- Application hostname: `ninja.riekiecdr.my.id`
- Separate domain document-root folder: `/home/riekiecd/ninja.riekiecdr.my.id`

Keep the application root outside the domain's public document root. Do not put game saves or server source code in `public_html` or the `ninja.riekiecdr.my.id` document-root folder.

The cleanest staging layout for this existing cPanel setup is:

```
/home/riekiecd/
  NinjaSaga/                 # shallow clone of this repository branch
    web/                     # game client and static assets
    server/                  # source copy from GitHub
  server/                    # existing Passenger app root
    app.js
    index.js
    amf.js
    stub.js
    chardata.js
    assetclone.js
    harga.js
    petdata.js
    bloodlinedata.js
    package.json
  ninjasaga-data/            # private, writable character storage
  ninja.riekiecdr.my.id/     # domain document root; keep separate
```

If **cPanel → Terminal** is available, run the following as your cPanel user. It clones only the staging branch, leaves the existing Passenger root and domain mapping in place, and copies only the runtime files the server imports. It deliberately does not copy the repository's `characters.json` or log files into the live data directory.

```sh
cd /home/riekiecd
git clone --depth 1 --branch online-test-prep https://github.com/nizarulnizarul/NinjaSaga.git NinjaSaga
mkdir -p /home/riekiecd/ninjasaga-data
cp /home/riekiecd/NinjaSaga/server/{app.js,index.js,amf.js,stub.js,chardata.js,assetclone.js,harga.js,petdata.js,bloodlinedata.js,package.json} /home/riekiecd/server/
```

If the `NinjaSaga` directory already exists, do not run `git clone` again into it. First inspect its contents and update it deliberately. The copy command replaces the cPanel-generated `app.js` placeholder and installs the server runtime files, while leaving Passenger's `public/` and `tmp/` folders alone.

The repository's `web/` directory is about 604 MiB across roughly 8,020 files. GRIV Starter lists 10 GB storage, so it fits the listed disk allowance, but the initial Git clone may take some time and account I/O is shared. Monitor cPanel resource usage.

The app serves static files from `NinjaSaga/web/` and AMF POST requests from the Passenger application root.

## Create the cPanel Node.js application

1. Open **cPanel → Software → Setup Node.js App**. GRIV describes Node.js Selector / Passenger on its Starter plan. If the menu is missing, ask GRIV to confirm Node.js Selector is enabled for your account.
2. Create an application and select **Node.js 24**.
3. Set the application mode to **Production**.
4. Set the application root to the repository's `server` directory (for example, `NinjaSaga/server`, relative to your home directory).
5. Set the startup file to `app.js` (the standard Passenger/CloudLinux startup filename).
6. Map the application to a dedicated subdomain you control, such as `ninja.riekiecdr.my.id`, at the root path `/`.
7. Create the application.

The included `server/package.json` uses only Node.js built-in modules, so there are no third-party npm packages to install. If cPanel shows a Run NPM Install action, it is safe to run.

## Environment variables

In the Node.js application's environment-variable settings, add:

| Name | Value |
|---|---|
| `NINJASAGA_DATA_DIR` | `/home/riekiecd/ninjasaga-data` |
| `NINJASAGA_WEB_ROOT` | `/home/riekiecd/NinjaSaga/web` |
| `MAX_AMF_BODY_BYTES` | `8388608` |

Passenger supplies the application port through `PORT`; do not set `PORT` manually. Leave `HOST` unset so the server uses its loopback default (`127.0.0.1`), matching cPanel's documented Passenger setup. These paths match the screenshots supplied for the account. Create the data directory first and ensure the cPanel account user can write to it. Do not put player saves under `public_html`.

After setting variables, save the app configuration and use **Restart** in cPanel.

## Test the application

Visit:

```text
https://ninja.riekiecdr.my.id/healthz
```

Expected response resembles:

```json
{"status":"ok","assetsReady":true}
```

If `assetsReady` is false, check that `NINJASAGA_WEB_ROOT` points to the directory containing `ninja_saga.swf`.

Then test a static asset URL and inspect the application log. Confirm that the host/domain and client endpoint configuration agree before attempting a Flash login.

## Your selected hostname: `ninja.riekiecdr.my.id`

Use `ninja.riekiecdr.my.id` as the Passenger application's primary hostname and map it to the application root path `/` in cPanel. The hostname was supplied by the owner, but its live DNS, cPanel mapping, and HTTPS certificate have **not** been verified from this deployment workflow.

Before configuring Passenger:

1. In cPanel, open **Domains** and confirm `ninja.riekiecdr.my.id` is listed and its document root is under your account. If it is not listed, add it as a subdomain/domain only if GRIV allows it for this account.
2. In the DNS Zone Editor (or the authoritative DNS provider), confirm the hostname's A record points to the IP address shown in GRIV's hosting details. Do not copy an IP address from another website or guess it.
3. After DNS points to GRIV and has propagated, open **cPanel → SSL/TLS Status** and run AutoSSL (or ask GRIV support to issue the free AutoSSL certificate). Test `https://ninja.riekiecdr.my.id/` before setting the app mapping.
4. In Setup Node.js App, map the app to `ninja.riekiecdr.my.id` at `/`. After the app is running, test `https://ninja.riekiecdr.my.id/healthz`.

Do not use the old `http://` URL for testing after AutoSSL is active; use HTTPS.

## Domain routing blocker to resolve before inviting testers

The original README describes three legacy hostnames: `ninjasaga.cc`, `cdn.ninjasaga.cc`, and `amf.ninjasaga.cc`. On shared hosting, do not assume all three can be mapped to a single Passenger application automatically. Ask GRIV support whether one Node.js application can be reached through multiple subdomains/aliases on your plan. If not, the client endpoints need a supported rewrite/proxy arrangement or a client-side configuration change to a domain you own.

The repository's `web/crossdomain.xml` currently allows cross-domain access broadly. Restrict it to the hostnames you control before wider testing.

## GRIV routing confirmation

Before choosing/registering a domain for the complete game, ask GRIV support:

> I have the Starter plan and want to run a Node.js 24 Passenger application from cPanel. The NinjaSaga client needs three hostnames (`ninjasaga.cc`, `cdn.ninjasaga.cc`, and `amf.ninjasaga.cc`) to route to one Node.js application. Can your shared hosting route multiple subdomains/aliases to the same CloudLinux Passenger app, including HTTPS, or should I use one hostname and change the Flash client's hard-coded service URLs? Can you confirm Node.js Selector is enabled for my account?

## Testing boundary

Keep the app accessible only to people you trust, and do not publish the endpoint broadly. There is currently no robust per-user authentication or request/session authorization in the AMF server. Do not accept real credentials, personal data, or payments through this build.
