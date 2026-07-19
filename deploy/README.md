# Hosting the Live Patch showcase

The in-browser demo on asobi.dev/docs/samples needs a backend that **actually
hot-reloads**, so it runs on a small volume-mounted box - not on Asobi managed
cloud.

## Why not Asobi cloud?

Managed Asobi envs run a **sealed bundle**: the Lua is fetched and extracted once
at boot, and `ASOBI_LUA_RELOAD=off`. A deploy ships a new bundle *generation*,
which redeploys the (single-node) env - a restart that drops connections. That is
the opposite of what this demo shows.

The live in-place hot-reload the demo proves - the running match re-scores while
players stay connected - is a **self-host / volume-mount** capability. So the
showcase runs where that capability is real.

## Run the showcase

```bash
docker compose -f deploy/docker-compose.showcase.yml up -d
```

This starts Postgres, the `asobi_lua` runtime with the game on a writable volume
(`ASOBI_LUA_RELOAD=auto`), and a `patcher` sidecar that rotates the scoring rule
(flat -> speed -> streak) every 18s by swapping `score.lua` and touching
`match.lua`. Visitors watch the rule change live, no terminal needed.

## Put it behind TLS

Terminate TLS in front (e.g. Caddy) and publish it as `livepatch.asobi.dev`:

```
livepatch.asobi.dev {
    reverse_proxy localhost:8086
}
```

Then point the site at it - in `asobi_site`'s `sys.config`:

```erlang
{asobi_site, [{livepatch_demo_host, <<"livepatch.asobi.dev">>}]}
```

Until that host is live, the samples-page widget falls back to a "run it
yourself" card, so the page is safe to ship first.

## Guest auth (no-account play)

The browser demo authenticates anonymously via `POST /api/v1/auth/guest`, so
visitors never create an account. Guest auth is opt-in and needs both halves
(asobi ADR 0004): the game declares it and the operator supplies a pepper.

The game side is already declared - `lua/config.lua` sets `guest_auth = true`.
The operator supplies only the pepper on the `asobi` service:

```yaml
    environment:
      ASOBI_GUEST_VERIFIER_PEPPER: "<a base64 pepper, e.g. openssl rand -base64 48>"
```

Use a base64/hex pepper from at least 32 random bytes - a shorter or
raw-bytes value fails closed (guest auth stays off). There is no
`ASOBI_GUEST_AUTH` env var. Until a valid pepper is present, `/auth/guest`
returns `403 guest_auth_disabled` and the widget shows the self-host card.
