# Beyond100 — Hundred Plus Mobile App

A Flutter healthcare concierge app. Builds to a web app served via Docker + Caddy.

---

## Local development

```bash
flutter pub get
flutter run -d chrome
```

---

## Docker — local testing

```bash
cp .env.sample .env
# Edit .env and set API_BASE_URL

# Build and run with a host-mapped port for direct browser access
docker compose build
docker run -d -p 8080:8080 --name beyond100-test beyond100-mobile:local

# Verify
curl http://localhost:8080/health   # → 200 OK
open http://localhost:8080          # open in browser

# Tear down
docker rm -f beyond100-test
```

---

## VPS deployment (host Caddy)

### Prerequisites

- Docker and Docker Compose installed on the VPS
- Caddy already running on the host (as a service or container)
- A domain pointed at the VPS (e.g. `app.beyond100.health`)

### 1. Clone and configure

```bash
git clone <repo-url> /opt/beyond100/mobile-app
cd /opt/beyond100/mobile-app

cp .env.sample .env
nano .env          # set API_BASE_URL to your backend URL
```

### 2. Start the app container

The compose file uses `expose` (not `ports`), so the container is only reachable from the host — not exposed directly to the internet.

```bash
docker compose up -d
```

Verify it is healthy:

```bash
docker compose ps          # Status should show "healthy"
docker compose logs -f     # Watch Caddy logs inside the container
```

### 3. Configure host Caddy

Add the following block to your host Caddyfile (typically `/etc/caddy/Caddyfile`):

```caddyfile
app.beyond100.health {
    reverse_proxy localhost:8080

    # Optional: tighten HSTS once you are confident TLS is stable
    # header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"

    log {
        output file /var/log/caddy/beyond100.log
        format json
    }
}
```

Reload Caddy (zero-downtime):

```bash
caddy reload --config /etc/caddy/Caddyfile
# or, if running as a systemd service:
systemctl reload caddy
```

Caddy handles TLS automatically via Let's Encrypt. No certificate setup needed.

### 4. Verify end-to-end

```bash
curl https://app.beyond100.health/health    # → 200 OK
curl -I https://app.beyond100.health/       # check headers
```

---

## GitHub Actions secret setup

The workflow reads environment variables from a single secret named `DOTENV`. Its value should be the full contents of your `.env` file:

1. Go to **Settings → Secrets and variables → Actions → New repository secret**
2. Name: `DOTENV`
3. Value: paste the contents of your `.env` file, e.g.
   ```
   API_BASE_URL=https://api.beyond100.health
   ```

The workflow writes this to a `.env` file before running `docker compose build`, so Compose picks up all variables automatically — no individual secrets needed per variable. To add a new env var later, just update the `DOTENV` secret value.

---

## Updating the deployment

The GitHub Actions workflow (`.github/workflows/docker.yml`) builds and pushes a new image to `ghcr.io` on every push to `main`. To pull and redeploy on the VPS:

```bash
cd /opt/beyond100/mobile-app
git pull
docker compose pull        # pull the new image from ghcr.io
docker compose up -d       # recreate the container (zero-downtime swap)
```

Or use the pre-built image directly instead of building on the VPS:

```yaml
# In docker-compose.yml, replace the build: block with:
services:
  web:
    image: ghcr.io/<your-github-org>/beyond100-mobile:edge
```

---

## Environment variables

| Variable       | Required | Description                                               |
| -------------- | -------- | --------------------------------------------------------- |
| `API_BASE_URL` | Yes      | Base URL of the Beyond100 backend API (no trailing slash) |
| `PORT`         | No       | Host port to map for local testing (default: `8080`)      |

Copy `.env.sample` to `.env` and fill in values. The `.env` file is gitignored and must never be committed.

<!-- FOR iOS app run commands:
cd /Users/adityapatidar/Documents/New_IIT/mobile-app
/Users/adityapatidar/development/flutter/bin/flutter run -d FE8C15E5-4AF4-4282-88BE-088F030080D3

/Users/adityapatidar/development/flutter/bin/flutter devices
xcrun simctl list devices available

xcrun simctl boot FE8C15E5-4AF4-4282-88BE-088F030080D3 -->
