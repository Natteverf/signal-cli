#!/bin/bash
set -euo pipefail

DATA=/config
PUID="${PUID:-1000}"
PGID="${PGID:-1000}"

# Drop privileges if started as root; if started with --user, just run as that user
if [ "$(id -u)" = "0" ]; then
  mkdir -p "$DATA"
  if [ "$(stat -c '%u:%g' "$DATA")" != "$PUID:$PGID" ]; then
    echo "==> Setting ownership of $DATA to $PUID:$PGID"
    chown -R "$PUID:$PGID" "$DATA"
  fi
  DROP=(setpriv --reuid="$PUID" --regid="$PGID" --clear-groups)
else
  DROP=()
fi
export HOME="$DATA"

get_name() {
  # Order: explicit argument > LINK_NAME env var > interactive prompt
  local name="${1:-${LINK_NAME:-}}"
  if [ -z "$name" ] && [ -t 0 ]; then
    read -r -p "Name for this linked device (shown in Signal): " name
  fi
  if [ -z "$name" ]; then
    echo "ERROR: no link name given. Set LINK_NAME (e.g. -e LINK_NAME=my-app)," >&2
    echo "       or run interactively (-it) to be prompted." >&2
    exit 1
  fi
  printf '%s' "$name"
}

do_link() {
  local name
  name="$(get_name "${1:-}")"
  echo "==> Linking as '$name'. In Signal: Settings > Linked devices > Link new device"
  "${DROP[@]}" signal-cli --config "$DATA" link -n "$name" | while IFS= read -r line; do
    echo "$line"
    case "$line" in
      sgnl://*) printf '%s' "$line" | qrencode -t ANSIUTF8 ;;
    esac
  done
}

is_linked() {
  [ -f "$DATA/data/accounts.json" ] && grep -q '"number"' "$DATA/data/accounts.json"
}

# One-off manual re-link: docker compose run --rm signal-cli relink [name]
if [ "${1:-}" = "relink" ]; then
  do_link "${2:-}"
  exit 0
fi

# Normal start: link first if nothing is linked yet (or if forced)
if [ "${1:-}" = "daemon" ]; then
  if [ "${FORCE_LINK:-false}" = "true" ] || ! is_linked; then
    do_link
  fi
fi

exec "${DROP[@]}" signal-cli --config "$DATA" "$@"
