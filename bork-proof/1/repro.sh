#!/usr/bin/env bash
# Proof for step 3.6-package-ls: this step and the steps it needs, in guide order.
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

# --- step 1.1-apt-update
printf '%s' 'YXB0LWdldCB1cGRhdGU=' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
run_as 'root' '/root' 600 "$tmp/c0" || { echo "step 1.1-apt-update failed before the step under test" >&2; exit 125; }

# --- step 1.1-apt-install
printf '%s' 'YXB0LWdldCBpbnN0YWxsIC15IGN1cmwganEgdGFy' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
printf '%s' 'Y29tbWFuZCAtdiBjdXJsICYmIGNvbW1hbmQgLXYganEgJiYgY29tbWFuZCAtdiB0YXI=' | base64 -d > "$tmp/k1"; fill "$tmp/k1"
if ! run_as 'root' '/root' 60 "$tmp/k1" >/dev/null 2>&1; then
  run_as 'root' '/root' 600 "$tmp/c1" || { echo "step 1.1-apt-install failed before the step under test" >&2; exit 125; }
fi

# --- step 1.2-download
printf '%s' 'Y3VybCAtZkwgXAotbyBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6IFwKaHR0cHM6Ly9naXRodWIuY29tL2xvZ29zLWNvL2xvZ29zLWxvZ29zY29yZS1jbGkvcmVsZWFzZXMvZG93bmxvYWQvMC40LjAvbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
printf '%s' 'dGVzdCAtcyAvcm9vdC9sb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6' | base64 -d > "$tmp/k2"; fill "$tmp/k2"
if ! run_as 'root' '/root' 60 "$tmp/k2" >/dev/null 2>&1; then
  run_as 'root' '/root' 900 "$tmp/c2" || { echo "step 1.2-download failed before the step under test" >&2; exit 125; }
fi

# --- step 1.2-verify-archive
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwozYjQ2NmZmNDA1M2MwYTVmYjcwZDhhN2M4ZGQ0YjQzNWE2OTEwZmU2ZTVmNmU1ZTlmN2UzZTE0ZTIyNGQ0MzQ5ICBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6CkVPRg==' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
run_as 'root' '/root' 60 "$tmp/c3" || { echo "step 1.2-verify-archive failed before the step under test" >&2; exit 125; }

# --- step 1.2-extract
printf '%s' 'dGFyIC14emYgbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c4"; fill "$tmp/c4"
run_as 'root' '/root' 120 "$tmp/c4" || { echo "step 1.2-extract failed before the step under test" >&2; exit 125; }

# --- step 1.3-verify-appimage
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwpiNzY0NDVjNzY3NzE5OGMxZjkyNmZmNmU1MTYxYjNhYjY2NWExMjUzMWVkMmRkMGQ1ZjFjNWJjNjYwMTE3ZGUwICBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UKRU9G' | base64 -d > "$tmp/c5"; fill "$tmp/c5"
run_as 'root' '/root' 60 "$tmp/c5" || { echo "step 1.3-verify-appimage failed before the step under test" >&2; exit 125; }

# --- step 1.4-install
printf '%s' 'aW5zdGFsbCAtbTc1NSBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UgL3Vzci9sb2NhbC9iaW4vbG9nb3NjdGw=' | base64 -d > "$tmp/c6"; fill "$tmp/c6"
run_as 'root' '/root' 60 "$tmp/c6" || { echo "step 1.4-install failed before the step under test" >&2; exit 125; }

# --- step 2.1-useradd
printf '%s' 'dXNlcmFkZCAtLXN5c3RlbSAtLWhvbWUgL3Zhci9saWIvbG9nb3Mtbm9kZSAtLWNyZWF0ZS1ob21lIC0tc2hlbGwgL3Vzci9zYmluL25vbG9naW4gbG9nb3M=' | base64 -d > "$tmp/c7"; fill "$tmp/c7"
printf '%s' 'aWQgbG9nb3M=' | base64 -d > "$tmp/k7"; fill "$tmp/k7"
if ! run_as 'root' '/root' 60 "$tmp/k7" >/dev/null 2>&1; then
  run_as 'root' '/root' 60 "$tmp/c7" || { echo "step 2.1-useradd failed before the step under test" >&2; exit 125; }
fi

# --- step 2.1-mkdir-logosctl
printf '%s' 'bWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGw=' | base64 -d > "$tmp/c8"; fill "$tmp/c8"
run_as 'root' '/root' 30 "$tmp/c8" || { echo "step 2.1-mkdir-logosctl failed before the step under test" >&2; exit 125; }

# --- step 2.1-mkdir-blockchain
printf '%s' 'bWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0' | base64 -d > "$tmp/c9"; fill "$tmp/c9"
run_as 'root' '/root' 30 "$tmp/c9" || { echo "step 2.1-mkdir-blockchain failed before the step under test" >&2; exit 125; }

# --- step 2.1-mkdir-storage
printf '%s' 'bWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9zdG9yYWdlLW1vZHVsZQ==' | base64 -d > "$tmp/c10"; fill "$tmp/c10"
run_as 'root' '/root' 30 "$tmp/c10" || { echo "step 2.1-mkdir-storage failed before the step under test" >&2; exit 125; }

# --- step 2.1-mkdir-delivery
printf '%s' 'bWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGU=' | base64 -d > "$tmp/c11"; fill "$tmp/c11"
run_as 'root' '/root' 30 "$tmp/c11" || { echo "step 2.1-mkdir-delivery failed before the step under test" >&2; exit 125; }

# --- step 2.1-chown
printf '%s' 'Y2hvd24gLVIgbG9nb3M6bG9nb3MgL3Zhci9saWIvbG9nb3Mtbm9kZQ==' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
run_as 'root' '/root' 30 "$tmp/c12" || { echo "step 2.1-chown failed before the step under test" >&2; exit 125; }

# --- step 2.1-chmod
printf '%s' 'Y2htb2QgNzAwIC92YXIvbGliL2xvZ29zLW5vZGUvLmxvZ29zY3Rs' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
run_as 'root' '/root' 30 "$tmp/c13" || { echo "step 2.1-chmod failed before the step under test" >&2; exit 125; }

# --- step 3.2-config-set
printf '%s' 'cHJpbnRmICd7fVxuJyB8IGxvZ29zY3RsIGRhZW1vbiBjb25maWcgc2V0IC0=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
run_as 'logos' '/var/lib/logos-node' 60 "$tmp/c14" || { echo "step 3.2-config-set failed before the step under test" >&2; exit 125; }

# --- step 3.3-daemon-start-detach
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXJ0IC0tZGV0YWNo' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
run_as 'logos' '/var/lib/logos-node' 300 "$tmp/c15" || { echo "step 3.3-daemon-start-detach failed before the step under test" >&2; exit 125; }

# --- step 3.4-catalog-refresh
printf '%s' 'bG9nb3NjdGwgY2F0YWxvZyByZWZyZXNo' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c16" || { echo "step 3.4-catalog-refresh failed before the step under test" >&2; exit 125; }

# --- step 3.5-install-blockchain
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBpbnN0YWxsIGJsb2NrY2hhaW5fbW9kdWxlIFwKLS12ZXJzaW9uIDAuNC4wIFwKLS1yb290LWhhc2ggNzliYzM1ZTg1NTlhZDQzMGRmYTc4YWUyYzEwNTIwZDg5ZGFmZTRkOWQ4OWFmYjJiZDE5MWM3NmUyZTBmZTZjZSBcCi0teWVz' | base64 -d > "$tmp/c17"; fill "$tmp/c17"
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBscyAtLXR5cGUgY29yZSB8IGdyZXAgLXEgJ2Jsb2NrY2hhaW5fbW9kdWxlIDAuNC4wJw==' | base64 -d > "$tmp/k17"; fill "$tmp/k17"
if ! run_as 'logos' '/var/lib/logos-node' 60 "$tmp/k17" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node' 1800 "$tmp/c17" || { echo "step 3.5-install-blockchain failed before the step under test" >&2; exit 125; }
fi

# --- step 3.5-install-storage
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBpbnN0YWxsIHN0b3JhZ2VfbW9kdWxlIFwKLS12ZXJzaW9uIDMuMS4wIFwKLS1yb290LWhhc2ggOGNhNjQ4NjA5MmRjZWEzMjRmNTc2OGQzNjJlZjU0MGE4YjE3ZmEzNDQ5YmYwMmEyNWRiMzYwMTI1OTY2YmFhYiBcCi0teWVz' | base64 -d > "$tmp/c18"; fill "$tmp/c18"
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBscyAtLXR5cGUgY29yZSB8IGdyZXAgLXEgJ3N0b3JhZ2VfbW9kdWxlIDMuMS4wJw==' | base64 -d > "$tmp/k18"; fill "$tmp/k18"
if ! run_as 'logos' '/var/lib/logos-node' 60 "$tmp/k18" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node' 1800 "$tmp/c18" || { echo "step 3.5-install-storage failed before the step under test" >&2; exit 125; }
fi

# --- step 3.5-install-delivery
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBpbnN0YWxsIGRlbGl2ZXJ5X21vZHVsZSBcCi0tdmVyc2lvbiAwLjQuMCBcCi0tcm9vdC1oYXNoIDkwNjNlNjdjOTRkZDg2MmU3YTEzZmEyMmZjNzc4ZjFkZWRjMDc5Yzc1OTJjNWNiNjRkYzJhNWE2YjNlMjg1NzEgXAotLXllcw==' | base64 -d > "$tmp/c19"; fill "$tmp/c19"
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBscyAtLXR5cGUgY29yZSB8IGdyZXAgLXEgJ2RlbGl2ZXJ5X21vZHVsZSAwLjQuMCc=' | base64 -d > "$tmp/k19"; fill "$tmp/k19"
if ! run_as 'logos' '/var/lib/logos-node' 60 "$tmp/k19" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node' 1800 "$tmp/c19" || { echo "step 3.5-install-delivery failed before the step under test" >&2; exit 125; }
fi

# --- step 3.6-package-ls
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBscyAtLXR5cGUgY29yZQ==' | base64 -d > "$tmp/c20"; fill "$tmp/c20"
out="$tmp/out"; fail=0
run_as 'logos' '/var/lib/logos-node' 60 "$tmp/c20" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- 'blockchain_module 0.4.0' "$out" || fail=1
grep -qF -- 'delivery_module 0.4.0' "$out" || fail=1
grep -qF -- 'storage_module 3.1.0' "$out" || fail=1
exit "$fail"
