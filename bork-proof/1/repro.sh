#!/usr/bin/env bash
# Proof for step 1-fuse: the steps it needs, in order, then the step.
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

# --- step 1-apt
printf '%s' 'YXB0LWdldCB1cGRhdGUKYXB0LWdldCBpbnN0YWxsIC15IGN1cmwganEgdGFy' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
run_as 'root' '/' 1200 "$tmp/c0" || { echo "step 1-apt failed before the step under test" >&2; exit 125; }

# --- step 1-fuse
printf '%s' 'c3VkbyBhcHQgaW5zdGFsbCBmdXNlIGxpYmZ1c2UydDY0' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
out="$tmp/out"; fail=0
run_as 'root' '/' 1200 "$tmp/c1" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1

exit "$fail"
