# policy.py — the entire egress enforcement, on one screen.
#
# mitmproxy addon. Three rules:
#   1. Default-deny: only allowlisted hosts may leave the cage at all.
#   2. Selective MITM: decrypt ONLY graph.microsoft.com (so we can see the method).
#      Everything else (the LLM gateway, login) passes through end-to-end,
#      untouched — so Claude's traffic is never intercepted and never breaks.
#   3. Read-only Graph: on the decrypted Graph connection, allow GET/HEAD/OPTIONS,
#      block every write method (POST/PUT/PATCH/DELETE) with a 403.
#
# That's the whole security story. Change ALLOWED / READ_METHODS to retune.

from mitmproxy import http, tls

# Hosts the cage may reach. Everything else is denied at CONNECT.
ALLOWED = {
    "ai-gateway.example.com",     # LLM gateway (Bedrock) — passthrough
    "graph.microsoft.com",            # Microsoft Graph — MITM'd, read-only
    "login.microsoftonline.com",      # token use — passthrough
}

# Only these hosts are decrypted. Keep this as small as possible.
MITM_HOSTS = {"graph.microsoft.com"}

READ_METHODS = {"GET", "HEAD", "OPTIONS"}


def http_connect(flow: http.HTTPFlow) -> None:
    # Fires on the CONNECT for every HTTPS request. Default-deny by host.
    if flow.request.host not in ALLOWED:
        flow.response = http.Response.make(
            403, b"egress denied: host not on allowlist\n"
        )


def tls_clienthello(data: tls.ClientHelloData) -> None:
    # Pass through (do NOT decrypt) anything we don't need to inspect.
    sni = data.client_hello.sni or ""
    if sni not in MITM_HOSTS:
        data.ignore_connection = True


def request(flow: http.HTTPFlow) -> None:
    # Only reached for decrypted hosts (= Graph). Enforce read-only by method.
    if flow.request.pretty_host in MITM_HOSTS and flow.request.method not in READ_METHODS:
        flow.response = http.Response.make(
            403,
            b'{"error":"write blocked at egress proxy (read-only policy)"}',
            {"Content-Type": "application/json"},
        )
