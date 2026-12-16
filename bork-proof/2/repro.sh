#!/usr/bin/env bash
# Proof for step 6-mix: the steps it needs, in order, then the step.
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
printf '%s' 'YXB0LWdldCBpbnN0YWxsIC15IGZ1c2UgbGliZnVzZTJ0NjQ=' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
run_as 'root' '/' 1200 "$tmp/c1" || { echo "step 1-fuse failed before the step under test" >&2; exit 125; }

# --- step 1-download
printf '%s' 'Y3VybCAtZkwgXAotbyBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6IFwKaHR0cHM6Ly9naXRodWIuY29tL2xvZ29zLWNvL2xvZ29zLWxvZ29zY29yZS1jbGkvcmVsZWFzZXMvZG93bmxvYWQvMC40LjAvbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
run_as 'root' '/root' 1200 "$tmp/c2" || { echo "step 1-download failed before the step under test" >&2; exit 125; }

# --- step 1-verify-archive
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwozYjQ2NmZmNDA1M2MwYTVmYjcwZDhhN2M4ZGQ0YjQzNWE2OTEwZmU2ZTVmNmU1ZTlmN2UzZTE0ZTIyNGQ0MzQ5ICBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6CkVPRgoKdGFyIC14emYgbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
run_as 'root' '/root' 600 "$tmp/c3" || { echo "step 1-verify-archive failed before the step under test" >&2; exit 125; }

# --- step 1-verify-appimage
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwpiNzY0NDVjNzY3NzE5OGMxZjkyNmZmNmU1MTYxYjNhYjY2NWExMjUzMWVkMmRkMGQ1ZjFjNWJjNjYwMTE3ZGUwICBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UKRU9G' | base64 -d > "$tmp/c4"; fill "$tmp/c4"
run_as 'root' '/root' 600 "$tmp/c4" || { echo "step 1-verify-appimage failed before the step under test" >&2; exit 125; }

# --- step 1-install
printf '%s' 'aW5zdGFsbCAtbTc1NSBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UgL3Vzci9sb2NhbC9iaW4vbG9nb3NjdGw=' | base64 -d > "$tmp/c5"; fill "$tmp/c5"
run_as 'root' '/root' 600 "$tmp/c5" || { echo "step 1-install failed before the step under test" >&2; exit 125; }

# --- step 1-version
printf '%s' 'bG9nb3NjdGwgLS12ZXJzaW9u' | base64 -d > "$tmp/c6"; fill "$tmp/c6"
run_as 'root' '/' 600 "$tmp/c6" || { echo "step 1-version failed before the step under test" >&2; exit 125; }

# --- step 2-user
printf '%s' 'dXNlcmFkZCAtLXN5c3RlbSAtLWhvbWUgL3Zhci9saWIvbG9nb3Mtbm9kZSAtLWNyZWF0ZS1ob21lIC0tc2hlbGwgL3Vzci9zYmluL25vbG9naW4gbG9nb3MKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGwKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0Cm1rZGlyIC1wIC92YXIvbGliL2xvZ29zLW5vZGUvc3RvcmFnZS1tb2R1bGUKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKY2hvd24gLVIgbG9nb3M6bG9nb3MgL3Zhci9saWIvbG9nb3Mtbm9kZQpjaG1vZCA3MDAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGw=' | base64 -d > "$tmp/c7"; fill "$tmp/c7"
printf '%s' 'aWQgbG9nb3M=' | base64 -d > "$tmp/k7"; fill "$tmp/k7"
if ! run_as 'root' '/' 60 "$tmp/k7" >/dev/null 2>&1; then
  run_as 'root' '/' 600 "$tmp/c7" || { echo "step 2-user failed before the step under test" >&2; exit 125; }
fi

# --- step 3-config
printf '%s' 'cHJpbnRmICd7fVxuJyB8IGxvZ29zY3RsIGRhZW1vbiBjb25maWcgc2V0IC0=' | base64 -d > "$tmp/c8"; fill "$tmp/c8"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c8" || { echo "step 3-config failed before the step under test" >&2; exit 125; }

# --- step 3-daemon-start
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXJ0IC0tZGV0YWNoCmxvZ29zY3RsIGRhZW1vbiBzdGF0dXM=' | base64 -d > "$tmp/c9"; fill "$tmp/c9"
run_as 'logos' '/var/lib/logos-node' 300 "$tmp/c9" || { echo "step 3-daemon-start failed before the step under test" >&2; exit 125; }

# --- step 3-catalog
printf '%s' 'bG9nb3NjdGwgY2F0YWxvZyByZWZyZXNo' | base64 -d > "$tmp/c10"; fill "$tmp/c10"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c10" || { echo "step 3-catalog failed before the step under test" >&2; exit 125; }

# --- step 3-install
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBpbnN0YWxsIGJsb2NrY2hhaW5fbW9kdWxlIFwKLS12ZXJzaW9uIDAuNC4zIFwKLS1yb290LWhhc2ggZTVmNmM1YTkxODE4NDdjYzRkZTgwNjY0N2U3ODBmMTQ1ZTU3MWY1ZDQyZGY0NzVkOGZhMGYzNzFlNGYwODU0NCBcCi0teWVzCmxvZ29zY3RsIHBhY2thZ2UgaW5zdGFsbCBzdG9yYWdlX21vZHVsZSBcCi0tdmVyc2lvbiAzLjEuMSBcCi0tcm9vdC1oYXNoIDcxNTdlNTJiMjE4NzUyNzE0YTZlNDI1NjU2MjBkYTZmMmJkOTZmOGVmZWVjZjUzYmU3MGZhOWYzM2NjZmQ5ZjkgXAotLXllcwpsb2dvc2N0bCBwYWNrYWdlIGluc3RhbGwgZGVsaXZlcnlfbW9kdWxlIFwKLS12ZXJzaW9uIDAuNC4yIFwKLS1yb290LWhhc2ggZTM1MDcwMmRiNGVhMTM5OWNlZDZlYjQxYTM2ZDFiMDI3MTI3NzFmYWVkYTIzZTc3MDEyNmQwMWIyNjViODcxZSBcCi0teWVzCmxvZ29zY3RsIHBhY2thZ2UgaW5zdGFsbCBsaWJwMnBfbW9kdWxlIFwKLS12ZXJzaW9uIDEuMS4yIFwKLS1yb290LWhhc2ggZDM5ZjhkMzU5OWM1NzE1NDFiNjlkZWQ0NTc1ZGJhZDIxYjA0N2ZiMzU1MzFiZGM1MTNmNzliOTNhOTk5ZTI5OCBcCi0teWVz' | base64 -d > "$tmp/c11"; fill "$tmp/c11"
run_as 'logos' '/var/lib/logos-node' 1800 "$tmp/c11" || { echo "step 3-install failed before the step under test" >&2; exit 125; }

# --- step 3-ls
printf '%s' 'bG9nb3NjdGwgcGFja2FnZSBscyAtLXR5cGUgY29yZQ==' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c12" || { echo "step 3-ls failed before the step under test" >&2; exit 125; }

# --- step 3-stop
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0b3A=' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c13" || { echo "step 3-stop failed before the step under test" >&2; exit 125; }

# --- step 4-start
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZQpsb2dvc2N0bCBkYWVtb24gc3RhcnQgLS1kZXRhY2g=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
run_as 'logos' '/var/lib/logos-node' 300 "$tmp/c14" || { echo "step 4-start failed before the step under test" >&2; exit 125; }

# --- step 4-status
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cw==' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c15" || { echo "step 4-status failed before the step under test" >&2; exit 125; }

# --- step 6-isrunning
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c16" || { echo "step 6-isrunning failed before the step under test" >&2; exit 125; }

# --- step 6-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IHwganEgIi5yZXN1bHQudmFsdWUgfCBmcm9tanNvbiIgPiBzdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgaW5pdCBAc3RvcmFnZS1jb25maWcuanNvbgpsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c17"; fill "$tmp/c17"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c17" || { echo "step 6-start failed before the step under test" >&2; exit 125; }

# --- step 6-running
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c18"; fill "$tmp/c18"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c18" || { echo "step 6-running failed before the step under test" >&2; exit 125; }

# --- step 6-download
printf '%s' 'Zm9yIGkgaW4gJChzZXEgMSAxMik7IGRvCiAgaWYgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBkb3dubG9hZFRvVXJsIHpEdlpSd3prenJyWUI2c1MxclJwUkx0NGdCaGMxcFdveVRTamtmc3pmbWoxc2VhWVlMQ1pcCiAgICAgIiQocHdkKS9mYXJld2VsbC10by13ZXN0cGhhbGlhLnBkZiIgZmFsc2UgNjU1MzYgZmFsc2UgZmFsc2UgfCBncmVwICcic3VjY2VzcyI6dHJ1ZSc7IHRoZW4gYnJlYWs7IGZpCiAgc2xlZXAgMTUKZG9uZQ==' | base64 -d > "$tmp/c19"; fill "$tmp/c19"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 900 "$tmp/c19" || { echo "step 6-download failed before the step under test" >&2; exit 125; }

# --- step 6-file
printf '%s' 'c3RhdCAtYyAlcyBmYXJld2VsbC10by13ZXN0cGhhbGlhLnBkZg==' | base64 -d > "$tmp/c20"; fill "$tmp/c20"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c20" || { echo "step 6-file failed before the step under test" >&2; exit 125; }

# --- step 6-mix
printf '%s' 'IyByZW1vdmUgZmlsZSBmcm9tIGRpc2sKcm0gLi9mYXJld2VsbC10by13ZXN0cGhhbGlhLnBkZgojIHJlbW92ZSBmaWxlIGZyb20gbm9kZQpsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHJlbW92ZSB6RHZaUnd6a3pycllCNnNTMXJScFJMdDRnQmhjMXBXb3lUU2prZnN6Zm1qMXNlYVlZTENaCiMgZG93bmxvYWQgYWdhaW4sIHRoaXMgdGltZSB1c2luZyBtaXgKbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBkb3dubG9hZFRvVXJsIHpEdlpSd3prenJyWUI2c1MxclJwUkx0NGdCaGMxcFdveVRTamtmc3pmbWoxc2VhWVlMQ1pcCiAgICIkKHB3ZCkvZmFyZXdlbGwtdG8td2VzdHBoYWxpYS5wZGYiIGZhbHNlIDY1NTM2IHRydWUgZmFsc2U=' | base64 -d > "$tmp/c21"; fill "$tmp/c21"
out="$tmp/out"; fail=0
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 900 "$tmp/c21" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- '"method":"downloadToUrl","module":"storage_module","result":{"error":null,"success":true' "$out" || fail=1
exit "$fail"
