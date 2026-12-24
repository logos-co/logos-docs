#!/usr/bin/env bash
# Proof for 8.4-udp: the steps it needs, in order, then the step itself.
# Where the step replaces text of the guide, the last command is the guide's own.
# A step that waits is polled to its deadline; one the guide calls temporary is tried again.
# Run as root on a fresh machine. Exit 1: the step fails. Exit 0: it holds.
set -u
tmp="$(mktemp -d /tmp/bork-proof.XXXXXX)" || exit 125
trap 'rm -rf "$tmp"' EXIT
chmod 755 "$tmp"
out="$tmp/out"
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
poll() { # <attempt> <every> <deadline>: until it holds
  local t0=$SECONDS
  while :; do "$1" && return 0; [ $((SECONDS - t0)) -lt "$3" ] || return 1; sleep "$2"; done
}
again() { # <attempt> <pause>...: once more after each pause
  local f="$1"; shift
  while :; do "$f" && return 0; [ $# -gt 0 ] || return 1; sleep "$1"; shift; done
}

# --- step 8.4-udp
printf '%s' 'c3MgLWx1bg==' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
att0() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c0" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '0.0.0.0:3000' "$out" || fail=1
  return "$fail"
}
att0; fail=$?
cat "$out"
[ "$fail" -eq 0 ] || exit 1
exit 0
