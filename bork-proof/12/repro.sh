#!/usr/bin/env bash
# Proof for step 5-leader-claim: the steps it needs, in order, then the step.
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

# --- step 4-start
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXJ0IC0tZGV0YWNo' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
run_as 'logos' '/var/lib/logos-node' 300 "$tmp/c0" || { echo "step 4-start failed before the step under test" >&2; exit 125; }

# --- step 5-peers
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmNhdCA+IHBlZXJzLmpzb24gPDxFT0YKewogICJpbml0aWFsX3BlZXJzIjogWwogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAwL3F1aWMtdjEvcDJwLzEyRDNLb29XRnJvdVhmbXJSNG5zTE10RTd3dTE1RG9NSjZWdG9VdEhpblJFWkN2YldIYXIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAxL3F1aWMtdjEvcDJwLzEyRDNLb29XSlJHYXU4TTFyalQ3UjVlNFlZc2dkRmhzTVgzNW5SRHRNd0NEanhRa1hBSHoiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAyL3F1aWMtdjEvcDJwLzEyRDNLb29XUVhKYXZNRFRSc2NqYXVGU2dWQUIxVkxCNlJ6cHkydVk1U1U5VGs3OTI3dGIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC81MDAwMS9xdWljLXYxL3AycC8xMkQzS29vV1NRYzdDY0d0dldEUEYxeUNiQnRoRm5RanByZkNWSG1mbU5EVXJTbXFRc1UxIgogIF0KfQpFT0Y=' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c1" || { echo "step 5-peers failed before the step under test" >&2; exit 125; }

# --- step 5-generate
printf '%s' 'bG9nb3NjdGwgbW9kdWxlIGxvYWQgYmxvY2tjaGFpbl9tb2R1bGUKY2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmxvZ29zY3RsIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgZ2VuZXJhdGVfdXNlcl9jb25maWcgQHBlZXJzLmpzb24KY2htb2QgNjAwIC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAvdmFyL2xpYi9sb2dvcy1ub2RlL2tleXN0b3JlLnlhbWw=' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
printf '%s' 'dGVzdCAtcyAvdmFyL2xpYi9sb2dvcy1ub2RlL2tleXN0b3JlLnlhbWw=' | base64 -d > "$tmp/k2"; fill "$tmp/k2"
if ! run_as 'logos' '/var/lib/logos-node' 60 "$tmp/k2" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c2" || { echo "step 5-generate failed before the step under test" >&2; exit 125; }
fi

# --- step 5-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBzdGFydCAvdmFyL2xpYi9sb2dvcy1ub2RlL3VzZXJfY29uZmlnLnlhbWwgIiI=' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
run_as 'logos' '/var/lib/logos-node' 300 "$tmp/c3" || { echo "step 5-start failed before the step under test" >&2; exit 125; }

# --- step 5-online
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBnZXRfY3J5cHRhcmNoaWFfaW5mbyB8IGpxIC1yIC5yZXN1bHQudmFsdWUgfCBqcSAu' | base64 -d > "$tmp/c4"; fill "$tmp/c4"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c4" || { echo "step 5-online failed before the step under test" >&2; exit 125; }

# --- step 5-leader-claim
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBsZWFkZXJfY2xhaW0=' | base64 -d > "$tmp/c5"; fill "$tmp/c5"
out="$tmp/out"; fail=0
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c5" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- '"method":"leader_claim"' "$out" || fail=1
exit "$fail"
