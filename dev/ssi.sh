#!/bin/bash
# Local SSI test server helper.
#
#   ./dev/ssi.sh start     clone the site into /tmp and serve it on :8098
#   ./dev/ssi.sh refresh   re-clone the site (after editing nav/footer etc.)
#   ./dev/ssi.sh stop
#   ./dev/ssi.sh check     report whether the nav and footer resolved
#
# Uses macOS's built-in Apache with mod_include, so the SSI includes are
# resolved by a real SSI implementation rather than by the PHP router.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLONE="/tmp/medley-ssi"
CONF="/tmp/ssi-apache.conf"
CONF_SRC="$ROOT/dev/ssi-apache.conf"
HTTPD="/usr/sbin/httpd"

# Apache cannot read anything under ~/Documents (macOS TCC), so both the
# document root and the config file have to be staged outside it.
stage_conf() {
  cp "$CONF_SRC" "$CONF"
}

clone() {
  rm -rf "$CLONE"
  # APFS copy-on-write clone: instant, and the two copies do not diverge
  # until one of them is written to.
  cp -Rc "$ROOT" "$CLONE"
}

case "${1:-start}" in
  start)
    clone
    stage_conf
    "$HTTPD" -f "$CONF" -k start
    echo "SSI test server: http://127.0.0.1:8098"
    ;;
  refresh)
    clone
    stage_conf
    "$HTTPD" -f "$CONF" -k graceful
    echo "refreshed"
    ;;
  stop)
    "$HTTPD" -f "$CONF" -k stop 2>/dev/null || true
    echo "stopped"
    ;;
  check)
    for p in / /staffing.html /privacy-policy.html /security.html /rf-engineering.html \
             /emerging-technologies.html /it-services.html /rf-compliance.html \
             /rf_engineer_position.html /field-services.html; do
      out=$(curl -s "http://127.0.0.1:8098$p")
      nav=$(grep -c 'nav-services-menu' <<<"$out" || true)
      foot=$(grep -c '<footer>' <<<"$out" || true)
      raw=$(grep -c '<!--#include' <<<"$out" || true)
      code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:8098$p")
      printf '%-28s status:%s nav:%s footer:%s unresolved:%s\n' "$p" "$code" "$nav" "$foot" "$raw"
    done
    ;;
  *)
    echo "usage: $0 {start|refresh|stop|check}" >&2
    exit 1
    ;;
esac
