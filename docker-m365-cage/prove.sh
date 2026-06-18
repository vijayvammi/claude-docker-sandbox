#!/usr/bin/env bash
# Prove read-only enforcement against the running cage.
# Usage:
#   docker compose up -d egress          # start the proxy
#   ./prove.sh                           # run the matrix (dummy token is fine)
#
# A dummy token is enough — the proof is in the status codes:
#   GET  -> 401 (or 200 with a real token) : reached Graph  => READ ALLOWED
#   POST/PUT/PATCH/DELETE -> 403           : blocked at proxy => WRITE DENIED
# Same token, different outcome by method = enforcement is at the network layer.
set -euo pipefail

TOKEN="${ACCESS_TOKEN:-dummy-token-for-policy-proof}"
URL="https://graph.microsoft.com/v1.0/me"

call() { docker compose run --rm -T agent curl -s -o /dev/null -w '%{http_code}' -m 20 "$@"; }

printf '%-8s %-5s %s\n' METHOD CODE MEANING
printf '%-8s %-5s %s\n' ------ ---- -------
for M in GET POST PATCH PUT DELETE; do
  if [ "$M" = GET ]; then
    CODE=$(call -X GET -H "Authorization: Bearer $TOKEN" "$URL")
  else
    CODE=$(call -X "$M" -H "Authorization: Bearer $TOKEN" \
                -H 'Content-Type: application/json' -d '{}' "$URL")
  fi
  case "$CODE" in
    200|401) MEAN="reached Graph -> READ ALLOWED" ;;
    403)     MEAN="blocked at proxy -> WRITE DENIED" ;;
    000)     MEAN="connection blocked" ;;
    *)       MEAN="HTTP $CODE" ;;
  esac
  printf '%-8s %-5s %s\n' "$M" "$CODE" "$MEAN"
done

echo
echo "Bonus — exfiltration check (non-allowlisted host should be denied):"
EX=$(call -o /dev/null -w '%{http_code}' https://example.com || true)
printf '  example.com -> %s %s\n' "$EX" "$([ "$EX" = 000 ] || [ "$EX" = 403 ] && echo 'DENIED (good)' || echo 'REACHED (policy gap!)')"
