#!/usr/bin/env bash
# Proof for step 6-direct-file: the steps it needs, in order, then the step.
# Where the step replaces text of the guide, the last command is the guide's own.
# Run as root on a fresh machine. Exit 1: the step fails. Exit 0: it holds.
set -u
tmp="$(mktemp -d /tmp/bork-proof.XXXXXX)" || exit 125
trap 'rm -rf "$tmp"' EXIT
chmod 755 "$tmp"
fill() { # <file>: each <name> from FACT_<name>, - as _
  local n v e
  for n in $(grep -o '<[A-Za-z][A-Za-z0-9_-]*>' "$1" | sort -u | tr -d '<>'); do
    v="FACT_$(printf '%s' "$n" | tr '-' '_')"
    [ -n "${!v:-}" ] || continue
    e="$(printf '%s' "${!v}" | sed 's/[\\|&]/\\&/g')"
    sed -i "s|<$n>|$e|g" "$1"
  done
}
run_as() { # <user> <cwd> <seconds> <file>
  local h
  chmod 644 "$4"
  if [ "$1" = root ]; then ( cd "$2" && timeout "$3" bash -e "$4" )
  else h="$(getent passwd "$1" | cut -d: -f6)"; [ -n "$h" ] || { echo "no user $1" >&2; return 125; }
    timeout "$3" runuser -u "$1" -- env HOME="$h" bash -e -c 'cd "$1" && exec bash -e "$2"' _ "$2" "$4"
  fi
}

# --- step 6-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IHwganEgIi5yZXN1bHQudmFsdWUgfCBmcm9tanNvbiIgPiBzdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgaW5pdCBAc3RvcmFnZS1jb25maWcuanNvbgpsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgfCBncmVwIC1xICcicmVzdWx0Ijp0cnVlJw==' | base64 -d > "$tmp/k0"; fill "$tmp/k0"
if ! run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 60 "$tmp/k0" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 300 "$tmp/c0" || { echo "step 6-start failed before the step under test" >&2; exit 125; }
fi

# --- step 6-running
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c1" || { echo "step 6-running failed before the step under test" >&2; exit 125; }

# --- step 6-direct
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBkb3dubG9hZFRvVXJsIHpEdlpSd3prenJyWUI2c1MxclJwUkx0NGdCaGMxcFdveVRTamtmc3pmbWoxc2VhWVlMQ1pcCiAgICIkKHB3ZCkvZmFyZXdlbGwtdG8td2VzdHBoYWxpYS5wZGYiIGZhbHNlIDY1NTM2IGZhbHNlIGZhbHNl' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 300 "$tmp/c2" || { echo "step 6-direct failed before the step under test" >&2; exit 125; }

# --- step 6-direct-file
printf '%s' 'ZWNobyBzaXplPSQoc3RhdCAtYyAlcyBmYXJld2VsbC10by13ZXN0cGhhbGlhLnBkZiAyPi9kZXYvbnVsbCB8fCBlY2hvIDAp' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
out="$tmp/out"; fail=0
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c3" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- 'size=2276462' "$out" || fail=1
exit "$fail"
