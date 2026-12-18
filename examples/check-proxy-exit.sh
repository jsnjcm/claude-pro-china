#!/usr/bin/env bash
set -euo pipefail

# Proxy exit diagnostic for https://github.com/jsnjcm/claude-pro-china
# Usage:
#   ./examples/check-proxy-exit.sh
#   ./examples/check-proxy-exit.sh http://127.0.0.1:7890

PROXY_URL="${1:-${HTTPS_PROXY:-${https_proxy:-}}}"
TRACE_URL="https://www.cloudflare.com/cdn-cgi/trace"

if [[ -n "$PROXY_URL" ]]; then
  TRACE_OUTPUT="$(curl -fsS --max-time 10 -x "$PROXY_URL" "$TRACE_URL")"
else
  TRACE_OUTPUT="$(curl -fsS --max-time 10 "$TRACE_URL")"
fi

IP_VAL="$(printf '%s\n' "$TRACE_OUTPUT" | awk -F= '/^ip=/ {print $2}')"
LOC_VAL="$(printf '%s\n' "$TRACE_OUTPUT" | awk -F= '/^loc=/ {print $2}')"
WARP_VAL="$(printf '%s\n' "$TRACE_OUTPUT" | awk -F= '/^warp=/ {print $2}')"

echo "ip=${IP_VAL:-unknown} loc=${LOC_VAL:-unknown} warp=${WARP_VAL:-unknown}"
echo "Recommended exit regions for claude-pro-china: US GB DE FR NL"

case "${LOC_VAL:-}" in
  CN|HK|MO|RU|"")
    echo "ERROR: Restricted or unknown exit region (${LOC_VAL:-none}). Switch to a clean static residential node." >&2
    exit 2
    ;;
esac

if [[ "${WARP_VAL:-}" != "off" ]]; then
  echo "WARNING: Cloudflare WARP detected (warp=${WARP_VAL:-unknown}). Disable WARP to reduce shared-IP risk checks." >&2
  exit 2
fi

echo "OK: Clean non-restricted exit (${LOC_VAL}) with warp=off."
