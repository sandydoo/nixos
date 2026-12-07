# Exit 0 when a remote builder must be treated as unreachable.
#
# A failed probe is cached for `ttl` seconds.
# Later Nix build sessions then skip the builder at once instead of each
# waiting for the TCP connect timeout (about 75 s on macOS).
#
# Usage: nix-builder-down <host>

host=$1
ttl=600
if [ "$(id -u)" -eq 0 ]; then
  dir=/var/run/nix-builder-down
else
  dir=${TMPDIR:-/tmp}/nix-builder-down
fi
marker=$dir/$host

now=$(date +%s)

if [ -r "$marker" ]; then
  last=$(cat "$marker" 2>/dev/null || echo 0)
  if [ $((now - last)) -lt "$ttl" ]; then
    exit 0
  fi
fi

if { /sbin/ping -c 2 -t 2 -o -q "$host"; } >/dev/null 2>&1; then
  rm -f "$marker"
  exit 1
fi

mkdir -p "$dir" 2>/dev/null || exit 0
tmp=$(mktemp "$dir/.XXXXXX" 2>/dev/null) || exit 0
if ! { echo "$now" > "$tmp" && mv -f "$tmp" "$marker"; }; then
  rm -f "$tmp"
fi
exit 0
