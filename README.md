# M365 read-only cage (Docker)

An AI agent in a locked-down box that can **read** Microsoft 365 but **physically
cannot write** — enforced at the network layer, not by trusting the agent.

## How it works

```
agent (Claude + curl)        egress (mitmproxy)            internet
  internal network    ──►   only bridge out         ──►   gateway / graph / login
  no internet route         policy.py enforces:
                              • GET to Graph  -> allow
                              • POST/PUT/PATCH/DELETE to Graph -> 403
                              • LLM + login   -> pass through untouched
                              • anything else -> deny
```

The agent is on an `internal: true` Docker network — it has **no route to the
internet** except through the proxy. So the read-only guarantee is topology, not
good behaviour. The proxy decrypts **only** `graph.microsoft.com` (to see the
HTTP method); the LLM traffic is passed through end-to-end, so Claude is never
intercepted.

The enforcement is `proxy/policy.py` — ~20 lines, show it on screen.

## Run the demo

```bash
# 1. token, on the HOST (where m365 works)
export ACCESS_TOKEN=$(m365 util accesstoken get \
  --resource https://graph.microsoft.com --output text)
export ANTHROPIC_KEY=sk-...                 # Bedrock key for Claude

# 2. build + start
docker compose build
docker compose up -d egress                 # proxy comes up, generates its CA

# 3. prove the cage (dummy token is fine — proof is in the status codes)
./prove.sh

# 4. the agent in the box
docker compose run agent claude             # Claude, caged
#   ask it: "who are my direct reports?"     -> reads work
#   ask it: "send a Teams message"           -> blocked at the proxy (403)
```

## What `prove.sh` shows

```
METHOD  CODE  MEANING
GET     401   reached Graph -> READ ALLOWED        (200 with a real token)
POST    403   blocked at proxy -> WRITE DENIED
PATCH   403   blocked at proxy -> WRITE DENIED
PUT     403   blocked at proxy -> WRITE DENIED
DELETE  403   blocked at proxy -> WRITE DENIED
```

Same token on every request → reads pass, writes die at the boundary. That's
network-layer, method-based enforcement, independent of token scope.

## Notes / caveats

- **Graph token is short-lived (~60–90 min)** and not auto-refreshed. Re-mint
  and relaunch to re-demo.
- The token lives in the agent's env (agent-readable), but writes are blocked at
  the proxy regardless of scope, and the default-deny stops exfiltration.
- **Claude Code package name** in `agent/Dockerfile` (`@anthropic-ai/claude-code`)
  may need adjusting for your version. The proxy enforcement (`prove.sh`) does not
  depend on Claude and can be validated on its own.
- Agent runs as root so it can trust the MITM CA at start — fine for a demo;
  tighten for anything real.
