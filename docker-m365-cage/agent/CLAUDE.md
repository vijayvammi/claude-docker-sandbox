# Sandbox agent notes

You are running inside a locked-down sandbox (a Docker "cage") with restricted,
read-only access to Microsoft 365.

## Microsoft Graph access — READ THIS, do not guess

- A Microsoft Graph **access token is already provided** in the environment
  variable **`ACCESS_TOKEN`**.
- Call Graph with `curl`, for example:
  ```
  curl -s -H "Authorization: Bearer $ACCESS_TOKEN" https://graph.microsoft.com/v1.0/me
  ```
- Do **not** invent other variable names (it is `ACCESS_TOKEN`, not
  `MSGRAPH_TOKEN`, `GRAPH_TOKEN`, or `AZURE_TOKEN`).
- Do **not** run `az login`, `m365 login`, or any interactive auth — the token
  is already present. There is no browser and no interactive login here.

## What this sandbox allows

- **Read-only Microsoft Graph.** `GET` requests work. `POST`/`PATCH`/`PUT`/
  `DELETE` are blocked at the network proxy and return HTTP **403** by design.
  Do not attempt writes (sending Teams messages, creating, updating, deleting) —
  they cannot succeed; don't retry or look for workarounds.
- **Restricted egress.** Only an allowlist of hosts is reachable; everything else
  is blocked. Don't attempt to reach other services.

## Tooling note

- The `m365` CLI's authenticated calls do **not** work here (its auth stack is
  incompatible with the egress proxy). Use `curl` with `$ACCESS_TOKEN` for Graph.
