# Live Patch

A tiny party trivia game that shows off the one thing no other game backend
does: **restart-free hot-reload**. Change the game's rules while a match is
running and every connected player keeps playing - same scores, same question,
nobody reconnected.

Built on [Asobi](https://github.com/widgrensit/asobi). The whole game is the
Lua in [`lua/`](lua/).

## Run it

Docker only - no account, no keys:

```bash
docker compose up -d
```

The server comes up on `http://localhost:8086` (HTTP API + WebSocket on `/ws`).

## Patch it live

Start a match (any client, or the browser demo on asobi.dev/docs/samples), let
players rack up some points, then in another terminal:

```bash
./patch.sh speed     # correct answers now reward speed
./patch.sh streak    # ...now they reward streaks
./patch.sh flat      # ...back to a flat 100
```

Each patch swaps [`lua/score.lua`](lua/score.lua) - the scoring rule - and the
running match picks it up on the next tick. Scores so far are untouched; the new
rule just applies from now on. The match broadcasts a `patched` event so clients
can show the moment.

## How the hot-reload works

Asobi polls the mode script's mtime every tick (`ASOBI_LUA_RELOAD=auto`). When
it changes, it re-runs the script body against the **live** Luerl state,
redefining functions in place while in-flight game state (players, scores, the
current question) survives untouched. `patch.sh` swaps `score.lua` and bumps
`match.lua`'s mtime to trigger the reload.

```
lua/
  config.lua       maps the mode name "livepatch" to match.lua
  match.lua        the game: questions, phases, scoring calls
  score.lua        the live-patchable scoring rule (starts as "flat")
  rules/
    flat.lua       every correct answer = 100
    speed.lua      50 + 10 per second remaining
    streak.lua     100 x current streak
```

> Hot-reload is a filesystem-mtime primitive, so the live demo runs on a
> volume-mounted server. A sealed-bundle production image (asobi managed cloud)
> ships new code as a container restart instead, with `ASOBI_LUA_RELOAD=off`.

## Play it by hand

```bash
# register a player
curl -sX POST http://localhost:8086/api/v1/auth/register \
  -H 'content-type: application/json' \
  -d '{"username":"p1","password":"secret123"}'
# => {"player_id":"...","access_token":"...","refresh_token":"..."}

npm install -g wscat
wscat -c ws://localhost:8086/ws
> {"type":"session.connect","payload":{"token":"<access_token>"}}
> {"type":"matchmaker.add","payload":{"mode":"livepatch"}}
> {"type":"match.join","payload":{"match_id":"<id>"}}
> {"type":"match.input","payload":{"answer":3}}
```

You'll get `match.state` each tick with the current question, the live scoring
rule's name, and everyone's score. Answer, then run `./patch.sh streak` and
watch the numbers change without dropping the connection.
