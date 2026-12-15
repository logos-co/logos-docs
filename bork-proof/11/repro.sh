#!/usr/bin/env bash
# Proof for step 6.3-file: the steps it needs, in order, then the step.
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

# --- step 0-fuse
printf '%s' 'YXB0LWdldCB1cGRhdGUKYXB0LWdldCBpbnN0YWxsIC15IGZ1c2UgbGliZnVzZTJ0NjQ=' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
printf '%s' 'ZHBrZyAtcyBsaWJmdXNlMnQ2NCA+L2Rldi9udWxsIDI+JjE=' | base64 -d > "$tmp/k0"; fill "$tmp/k0"
if ! run_as 'root' '/' 60 "$tmp/k0" >/dev/null 2>&1; then
  run_as 'root' '/' 600 "$tmp/c0" || { echo "step 0-fuse failed before the step under test" >&2; exit 125; }
fi

# --- step 1.2-download
printf '%s' 'Y3VybCAtZkwgXAotbyBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6IFwKaHR0cHM6Ly9naXRodWIuY29tL2xvZ29zLWNvL2xvZ29zLWxvZ29zY29yZS1jbGkvcmVsZWFzZXMvZG93bmxvYWQvMC40LjAvbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
run_as 'root' '/root' 600 "$tmp/c1" || { echo "step 1.2-download failed before the step under test" >&2; exit 125; }

# --- step 1.2-verify-extract
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwozYjQ2NmZmNDA1M2MwYTVmYjcwZDhhN2M4ZGQ0YjQzNWE2OTEwZmU2ZTVmNmU1ZTlmN2UzZTE0ZTIyNGQ0MzQ5ICBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6CkVPRgoKdGFyIC14emYgbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
run_as 'root' '/root' 600 "$tmp/c2" || { echo "step 1.2-verify-extract failed before the step under test" >&2; exit 125; }

# --- step 1.3-verify-appimage
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwpiNzY0NDVjNzY3NzE5OGMxZjkyNmZmNmU1MTYxYjNhYjY2NWExMjUzMWVkMmRkMGQ1ZjFjNWJjNjYwMTE3ZGUwICBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UKRU9G' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
run_as 'root' '/root' 600 "$tmp/c3" || { echo "step 1.3-verify-appimage failed before the step under test" >&2; exit 125; }

# --- step 1.4-install
printf '%s' 'aW5zdGFsbCAtbTc1NSBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UgL3Vzci9sb2NhbC9iaW4vbG9nb3NjdGw=' | base64 -d > "$tmp/c4"; fill "$tmp/c4"
run_as 'root' '/root' 600 "$tmp/c4" || { echo "step 1.4-install failed before the step under test" >&2; exit 125; }

# --- step 1.5-version
printf '%s' 'bG9nb3NjdGwgLS12ZXJzaW9u' | base64 -d > "$tmp/c5"; fill "$tmp/c5"
run_as 'root' '/' 600 "$tmp/c5" || { echo "step 1.5-version failed before the step under test" >&2; exit 125; }

# --- step 2.1-user
printf '%s' 'dXNlcmFkZCAtLXN5c3RlbSAtLWhvbWUgL3Zhci9saWIvbG9nb3Mtbm9kZSAtLWNyZWF0ZS1ob21lIC0tc2hlbGwgL3Vzci9zYmluL25vbG9naW4gbG9nb3MKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGwKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0Cm1rZGlyIC1wIC92YXIvbGliL2xvZ29zLW5vZGUvc3RvcmFnZS1tb2R1bGUKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKY2hvd24gLVIgbG9nb3M6bG9nb3MgL3Zhci9saWIvbG9nb3Mtbm9kZQpjaG1vZCA3MDAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGw=' | base64 -d > "$tmp/c6"; fill "$tmp/c6"
printf '%s' 'aWQgbG9nb3M=' | base64 -d > "$tmp/k6"; fill "$tmp/k6"
if ! run_as 'root' '/' 60 "$tmp/k6" >/dev/null 2>&1; then
  run_as 'root' '/' 600 "$tmp/c6" || { echo "step 2.1-user failed before the step under test" >&2; exit 125; }
fi

# --- step 3.2-config
printf '%s' 'cHJpbnRmICd7fVxuJyB8IGxvZ29zY3RsIGRhZW1vbiBjb25maWcgc2V0IC0=' | base64 -d > "$tmp/c7"; fill "$tmp/c7"
run_as 'logos' '/' 600 "$tmp/c7" || { echo "step 3.2-config failed before the step under test" >&2; exit 125; }

# --- step 3.3-daemon-temp
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXJ0IC0tZGV0YWNoCmxvZ29zY3RsIGRhZW1vbiBzdGF0dXM=' | base64 -d > "$tmp/c8"; fill "$tmp/c8"
run_as 'logos' '/' 600 "$tmp/c8" || { echo "step 3.3-daemon-temp failed before the step under test" >&2; exit 125; }

# --- step 3.7-daemon-stop
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0b3A=' | base64 -d > "$tmp/c9"; fill "$tmp/c9"
run_as 'logos' '/' 600 "$tmp/c9" || { echo "step 3.7-daemon-stop failed before the step under test" >&2; exit 125; }

# --- step 4.2-daemon-start
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZSAmJiBsb2dvc2N0bCBkYWVtb24gc3RhcnQgLS1kZXRhY2g=' | base64 -d > "$tmp/c10"; fill "$tmp/c10"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c10" || { echo "step 4.2-daemon-start failed before the step under test" >&2; exit 125; }

# --- step 4.3-daemon-status
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cw==' | base64 -d > "$tmp/c11"; fill "$tmp/c11"
run_as 'logos' '/' 600 "$tmp/c11" || { echo "step 4.3-daemon-status failed before the step under test" >&2; exit 125; }

# --- step 6.1-storage-isrunning
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c12" || { echo "step 6.1-storage-isrunning failed before the step under test" >&2; exit 125; }

# --- step 6.2-storage-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IHwganEgIi5yZXN1bHQudmFsdWUgfCBmcm9tanNvbiIgPiBzdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgaW5pdCBAc3RvcmFnZS1jb25maWcuanNvbgpsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgfCBncmVwIC1xICcicmVzdWx0Ijp0cnVlJw==' | base64 -d > "$tmp/k13"; fill "$tmp/k13"
if ! run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 60 "$tmp/k13" >/dev/null 2>&1; then
  run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c13" || { echo "step 6.2-storage-start failed before the step under test" >&2; exit 125; }
fi

# --- step 6.2-storage-running
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
run_as 'logos' '/' 600 "$tmp/c14" || { echo "step 6.2-storage-running failed before the step under test" >&2; exit 125; }

# --- step 6.3-download
printf '%s' 'Zm9yIGkgaW4gJChzZXEgMSA2KTsgZG8KICBvdXQ9JChsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIGRvd25sb2FkVG9VcmwgekR2WlJ3emt6cnJZQjZzUzFyUnBSTHQ0Z0JoYzFwV295VFNqa2ZzemZtajFzZWFZWUxDWlwKICAgIiQocHdkKS9mYXJld2VsbC10by13ZXN0cGhhbGlhLnBkZiIgZmFsc2UgNjU1MzYgZmFsc2UgZmFsc2UpCiAgZWNobyAiJG91dCIKICBlY2hvICIkb3V0IiB8IGpxIC1lICcucmVzdWx0LnN1Y2Nlc3MgPT0gdHJ1ZScgPi9kZXYvbnVsbCAmJiBleGl0IDAKICBzbGVlcCAzMApkb25lCmV4aXQgMQ==' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c15" || { echo "step 6.3-download failed before the step under test" >&2; exit 125; }

# --- step 6.3-file
printf '%s' 'c3RhdCAtYyAlcyAvdmFyL2xpYi9sb2dvcy1ub2RlL2Jsb2NrY2hhaW4tbW9kdWxlLXRlc3RuZXQvZmFyZXdlbGwtdG8td2VzdHBoYWxpYS5wZGY=' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
out="$tmp/out"; fail=0
run_as 'logos' '/' 600 "$tmp/c16" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- '2276462' "$out" || fail=1
exit "$fail"
