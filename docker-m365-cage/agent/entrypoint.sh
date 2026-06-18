#!/bin/sh
# Runs as root: wait for the proxy's CA and trust it (additively, so real CAs
# still work for passed-through hosts). Then DROP to the non-root `node` user and
# exec the command — Claude Code refuses --dangerously-skip-permissions as root.
set -e

i=0
until [ -f /mitm-ca/mitmproxy-ca-cert.pem ] || [ "$i" -ge 120 ]; do
  sleep 0.5; i=$((i + 1))
done

if [ -f /mitm-ca/mitmproxy-ca-cert.pem ]; then
  cp /mitm-ca/mitmproxy-ca-cert.pem /usr/local/share/ca-certificates/mitmproxy.crt
  update-ca-certificates >/dev/null 2>&1 || true
fi

exec gosu node "$@"
