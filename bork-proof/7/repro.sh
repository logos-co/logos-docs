#!/usr/bin/env bash
# Proof for sd.7-active: the steps it needs, in order, then the step itself.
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

# --- step 0-fuse
printf '%s' 'YXB0LWdldCB1cGRhdGUgJiYgYXB0LWdldCBpbnN0YWxsIC15IGZ1c2UgbGliZnVzZTJ0NjQ=' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
att0() {
  local rc fail=0
  run_as 'root' '/' 900 "$tmp/c0" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
again att0 10 30 90 || { cat "$out" >&2; echo "step 0-fuse failed before the step under test" >&2; exit 125; }

# --- step 1.2-download
printf '%s' 'Y3VybCAtZkwgXAotbyBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6IFwKaHR0cHM6Ly9naXRodWIuY29tL2xvZ29zLWNvL2xvZ29zLWxvZ29zY29yZS1jbGkvcmVsZWFzZXMvZG93bmxvYWQvMC40LjAvbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
att1() {
  local rc fail=0
  run_as 'root' '/root' 900 "$tmp/c1" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
again att1 10 30 90 || { cat "$out" >&2; echo "step 1.2-download failed before the step under test" >&2; exit 125; }

# --- step 1.2-verify-extract
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwozYjQ2NmZmNDA1M2MwYTVmYjcwZDhhN2M4ZGQ0YjQzNWE2OTEwZmU2ZTVmNmU1ZTlmN2UzZTE0ZTIyNGQ0MzQ5ICBsb2dvc2N0bC14ODZfNjQtbGludXgudGFyLmd6CkVPRgoKdGFyIC14emYgbG9nb3NjdGwteDg2XzY0LWxpbnV4LnRhci5neg==' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
att2() {
  local rc fail=0
  run_as 'root' '/root' 600 "$tmp/c2" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'logosctl-x86_64-linux.tar.gz: OK' "$out" || fail=1
  return "$fail"
}
att2 || { cat "$out" >&2; echo "step 1.2-verify-extract failed before the step under test" >&2; exit 125; }

# --- step 1.3-verify-appimage
printf '%s' 'c2hhMjU2c3VtIC0tY2hlY2sgPDwnRU9GJwpiNzY0NDVjNzY3NzE5OGMxZjkyNmZmNmU1MTYxYjNhYjY2NWExMjUzMWVkMmRkMGQ1ZjFjNWJjNjYwMTE3ZGUwICBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UKRU9G' | base64 -d > "$tmp/c3"; fill "$tmp/c3"
att3() {
  local rc fail=0
  run_as 'root' '/root' 600 "$tmp/c3" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'logosctl-x86_64.AppImage: OK' "$out" || fail=1
  return "$fail"
}
att3 || { cat "$out" >&2; echo "step 1.3-verify-appimage failed before the step under test" >&2; exit 125; }

# --- step 1.4-install
printf '%s' 'aW5zdGFsbCAtbTc1NSBsb2dvc2N0bC14ODZfNjQuQXBwSW1hZ2UgL3Vzci9sb2NhbC9iaW4vbG9nb3NjdGw=' | base64 -d > "$tmp/c4"; fill "$tmp/c4"
att4() {
  local rc fail=0
  run_as 'root' '/root' 600 "$tmp/c4" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att4 || { cat "$out" >&2; echo "step 1.4-install failed before the step under test" >&2; exit 125; }

# --- step 1.5-version
printf '%s' 'bG9nb3NjdGwgLS12ZXJzaW9u' | base64 -d > "$tmp/c5"; fill "$tmp/c5"
att5() {
  local rc fail=0
  run_as 'root' '/root' 600 "$tmp/c5" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'logosctl version 0.4.0' "$out" || fail=1
  return "$fail"
}
att5 || { cat "$out" >&2; echo "step 1.5-version failed before the step under test" >&2; exit 125; }

# --- step 2.1-user
printf '%s' 'dXNlcmFkZCAtLXN5c3RlbSAtLWhvbWUgL3Zhci9saWIvbG9nb3Mtbm9kZSAtLWNyZWF0ZS1ob21lIC0tc2hlbGwgL3Vzci9zYmluL25vbG9naW4gbG9nb3MKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGwKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0Cm1rZGlyIC1wIC92YXIvbGliL2xvZ29zLW5vZGUvc3RvcmFnZS1tb2R1bGUKbWtkaXIgLXAgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKY2hvd24gLVIgbG9nb3M6bG9nb3MgL3Zhci9saWIvbG9nb3Mtbm9kZQpjaG1vZCA3MDAgL3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGw=' | base64 -d > "$tmp/c6"; fill "$tmp/c6"
att6() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c6" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
printf '%s' 'aWQgbG9nb3MgJiYgdGVzdCAtZCAvdmFyL2xpYi9sb2dvcy1ub2RlLy5sb2dvc2N0bA==' | base64 -d > "$tmp/k6"; fill "$tmp/k6"
if ! run_as 'root' '/' 60 "$tmp/k6" >/dev/null 2>&1; then
  att6 || { cat "$out" >&2; echo "step 2.1-user failed before the step under test" >&2; exit 125; }
fi

# --- step 3.2-config
printf '%s' 'cHJpbnRmICd7fVxuJyB8IGxvZ29zY3RsIGRhZW1vbiBjb25maWcgc2V0IC0=' | base64 -d > "$tmp/c7"; fill "$tmp/c7"
att7() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c7" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '"status":"ok"' "$out" || fail=1
  return "$fail"
}
att7 || { cat "$out" >&2; echo "step 3.2-config failed before the step under test" >&2; exit 125; }

# --- step 3.3-start-detached
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXJ0IC0tZGV0YWNoCmxvZ29zY3RsIGRhZW1vbiBzdGF0dXM=' | base64 -d > "$tmp/c8"; fill "$tmp/c8"
att8() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c8" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '"status":"running"' "$out" || fail=1
  return "$fail"
}
att8 || { cat "$out" >&2; echo "step 3.3-start-detached failed before the step under test" >&2; exit 125; }

# --- step 3.7-stop
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0b3A=' | base64 -d > "$tmp/c9"; fill "$tmp/c9"
att9() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c9" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'Daemon shutting down.' "$out" || fail=1
  return "$fail"
}
att9 || { cat "$out" >&2; echo "step 3.7-stop failed before the step under test" >&2; exit 125; }

# --- step 4.2-start
printf '%s' 'c2V0c2lkIG5vaHVwIGxvZ29zY3RsIGRhZW1vbiBzdGFydCA+IC92YXIvbGliL2xvZ29zLW5vZGUvZGFlbW9uLWZvcmVncm91bmQubG9nIDI+JjEgPCAvZGV2L251bGwgJiBzbGVlcCA4OyBjYXQgL3Zhci9saWIvbG9nb3Mtbm9kZS9kYWVtb24tZm9yZWdyb3VuZC5sb2c=' | base64 -d > "$tmp/c10"; fill "$tmp/c10"
att10() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c10" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'Logosctl daemon started' "$out" || fail=1
  return "$fail"
}
att10 || { cat "$out" >&2; echo "step 4.2-start failed before the step under test" >&2; exit 125; }

# --- step sd.1-unit
printf '%s' 'Y2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLnNlcnZpY2UgPDwnRU9GJwpbVW5pdF0KRGVzY3JpcHRpb249TG9nb3Mgbm9kZSBtYW5hZ2VkIGJ5IGxvZ29zY3RsCkFmdGVyPW5ldHdvcmstb25saW5lLnRhcmdldApXYW50cz1uZXR3b3JrLW9ubGluZS50YXJnZXQKCltTZXJ2aWNlXQpVc2VyPWxvZ29zCkdyb3VwPWxvZ29zCldvcmtpbmdEaXJlY3Rvcnk9L3Zhci9saWIvbG9nb3Mtbm9kZQpFbnZpcm9ubWVudD1IT01FPS92YXIvbGliL2xvZ29zLW5vZGUKRW52aXJvbm1lbnQ9TE9HT1NDVExfQ09ORklHX0RJUj0vdmFyL2xpYi9sb2dvcy1ub2RlLy5sb2dvc2N0bApFeGVjU3RhcnQ9L3Vzci9sb2NhbC9iaW4vbG9nb3NjdGwgZGFlbW9uIHN0YXJ0CkV4ZWNTdG9wPS91c3IvbG9jYWwvYmluL2xvZ29zY3RsIGRhZW1vbiBzdG9wClJlc3RhcnQ9YWx3YXlzClJlc3RhcnRTZWM9MTAKU3RhbmRhcmRPdXRwdXQ9am91cm5hbApTdGFuZGFyZEVycm9yPWpvdXJuYWwKCltJbnN0YWxsXQpXYW50ZWRCeT1tdWx0aS11c2VyLnRhcmdldApFT0Y=' | base64 -d > "$tmp/c11"; fill "$tmp/c11"
att11() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c11" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att11 || { cat "$out" >&2; echo "step sd.1-unit failed before the step under test" >&2; exit 125; }

# --- step sd.2-script
printf '%s' 'Y2F0ID4gL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAgPDwnRU9GJwojIS9iaW4vYmFzaAojIExvYWQgYW5kIHN0YXJ0IHRoZSBCbG9ja2NoYWluLCBTdG9yYWdlIGFuZCBEZWxpdmVyeSBtb2R1bGVzIG9uY2UgdGhlCiMgTG9nb3Mgbm9kZSBkYWVtb24gYW5zd2Vycy4gU2FmZSB0byBydW4gYWdhaW46IHNraXBzIHdoYXQgYWxyZWFkeSBydW5zLgpzZXQgLXUKZXhwb3J0IEhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpjZCAvdmFyL2xpYi9sb2dvcy1ub2RlCkw9L3Vzci9sb2NhbC9iaW4vbG9nb3NjdGwKbG9nKCkgeyBlY2hvICJsb2dvcy1ub2RlLWJvb3RzdHJhcDogJCoiOyB9CmxvYWRlZCgpIHsgJEwgbW9kdWxlIGxzIC0tbG9hZGVkIDI+L2Rldi9udWxsIHwgZ3JlcCAtcSAiXCJuYW1lXCI6XCIkMVwiLFwic3RhdHVzXCI6XCJsb2FkZWRcIiI7IH0KCmZvciBpIGluICQoc2VxIDEgMTIwKTsgZG8gJEwgZGFlbW9uIHN0YXR1cyA+L2Rldi9udWxsIDI+JjEgJiYgYnJlYWs7IHNsZWVwIDU7IGRvbmUKJEwgZGFlbW9uIHN0YXR1cyA+L2Rldi9udWxsIDI+JjEgfHwgeyBsb2cgImRhZW1vbiBub3QgYW5zd2VyaW5nIjsgZXhpdCAxOyB9CmxvZyAiZGFlbW9uIHVwIgoKIyBCbG9ja2NoYWluCmxvYWRlZCBibG9ja2NoYWluX21vZHVsZSB8fCAkTCBtb2R1bGUgbG9hZCBibG9ja2NoYWluX21vZHVsZQppZiAkTCBjYWxsIGJsb2NrY2hhaW5fbW9kdWxlIGdldF9jcnlwdGFyY2hpYV9pbmZvIDI+L2Rldi9udWxsIHwgZ3JlcCAtcSAnInN1Y2Nlc3MiOnRydWUnOyB0aGVuCiAgbG9nICJibG9ja2NoYWluIGFscmVhZHkgcnVubmluZyIKZWxzZQogICMgQWZ0ZXIgYSByZXN0YXJ0IHRoZSBjYWxsIGNhbiB0aW1lIG91dCBvciBzYXkgJ1JQQyBjYWxsIGZhaWxlZCcgd2hpbGUKICAjIHN0b3JlZCBibG9ja3MgcmVwbGF5OyB0aGUgbm9kZSBzdGlsbCBzdGFydHMuCiAgIyBBIHBhbmlja2VkIG5vZGUgYW5zd2VycyBnZXRfY3J5cHRhcmNoaWFfaW5mbyB3aXRoIHN1Y2Nlc3M6ZmFsc2UgYnV0IHJlZnVzZXMKICAjIHN0YXJ0IHdpdGggJ1RoZSBub2RlIGlzIGFscmVhZHkgcnVubmluZy4nLCBzbyByZWxlYXNlIGl0IGZpcnN0LgogICRMIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgc3RvcCA+L2Rldi9udWxsIDI+JjEKICAkTCBjYWxsIGJsb2NrY2hhaW5fbW9kdWxlIHN0YXJ0IC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAiIiB8fCBsb2cgImJsb2NrY2hhaW4gc3RhcnQgcmV0dXJuZWQgbm9uLXplcm87IG5vZGUgc3RpbGwgc3RhcnRpbmciCmZpCgojIFN0b3JhZ2UKbG9hZGVkIHN0b3JhZ2VfbW9kdWxlIHx8ICRMIG1vZHVsZSBsb2FkIHN0b3JhZ2VfbW9kdWxlCmlmICEgJEwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgMj4vZGV2L251bGwgfCBncmVwIC1xICcicmVzdWx0Ijp0cnVlJzsgdGhlbgogICRMIGNhbGwgc3RvcmFnZV9tb2R1bGUgbG9hZENvbmZpZ09yRGVmYXVsdCB8IGpxICIucmVzdWx0LnZhbHVlIHwgZnJvbWpzb24iID4gL3Zhci9saWIvbG9nb3Mtbm9kZS9zdG9yYWdlLWNvbmZpZy5qc29uCiAgJEwgY2FsbCBzdG9yYWdlX21vZHVsZSBpbml0IEAvdmFyL2xpYi9sb2dvcy1ub2RlL3N0b3JhZ2UtY29uZmlnLmpzb24KICAkTCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0CmZpCmZvciBpIGluICQoc2VxIDEgNjApOyBkbwogICRMIGNhbGwgc3RvcmFnZV9tb2R1bGUgaXNSdW5uaW5nIDI+L2Rldi9udWxsIHwgZ3JlcCAtcSAnInJlc3VsdCI6dHJ1ZScgJiYgeyBsb2cgInN0b3JhZ2UgcnVubmluZyI7IGJyZWFrOyB9CiAgc2xlZXAgNQpkb25lCgojIERlbGl2ZXJ5CmxvYWRlZCBkZWxpdmVyeV9tb2R1bGUgfHwgJEwgbW9kdWxlIGxvYWQgZGVsaXZlcnlfbW9kdWxlCmlmICRMIGNhbGwgZGVsaXZlcnlfbW9kdWxlIGdldE5vZGVJbmZvIElzUnVubmluZyAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgJyJ2YWx1ZSI6InRydWUiJzsgdGhlbgogIGxvZyAiZGVsaXZlcnkgYWxyZWFkeSBydW5uaW5nIgplbHNlCiAgJEwgY2FsbCBkZWxpdmVyeV9tb2R1bGUgY3JlYXRlTm9kZSBAL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUvY29uZmlnLmpzb24KICAkTCBjYWxsIGRlbGl2ZXJ5X21vZHVsZSBzdGFydApmaQpsb2cgImRvbmUiCkVPRgpjaG1vZCA3NTUgL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXA=' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
att12() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c12" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att12 || { cat "$out" >&2; echo "step sd.2-script failed before the step under test" >&2; exit 125; }

# --- step sd.3-unit
printf '%s' 'Y2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLWJvb3RzdHJhcC5zZXJ2aWNlIDw8J0VPRicKW1VuaXRdCkRlc2NyaXB0aW9uPUxvYWQgYW5kIHN0YXJ0IHRoZSBMb2dvcyBub2RlIG1vZHVsZXMKQWZ0ZXI9bG9nb3Mtbm9kZS5zZXJ2aWNlClJlcXVpcmVzPWxvZ29zLW5vZGUuc2VydmljZQpQYXJ0T2Y9bG9nb3Mtbm9kZS5zZXJ2aWNlCgpbU2VydmljZV0KVHlwZT1vbmVzaG90ClJlbWFpbkFmdGVyRXhpdD15ZXMKVXNlcj1sb2dvcwpHcm91cD1sb2dvcwpXb3JraW5nRGlyZWN0b3J5PS92YXIvbGliL2xvZ29zLW5vZGUKRW52aXJvbm1lbnQ9SE9NRT0vdmFyL2xpYi9sb2dvcy1ub2RlCkVudmlyb25tZW50PUxPR09TQ1RMX0NPTkZJR19ESVI9L3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGwKRXhlY1N0YXJ0PS91c3IvbG9jYWwvYmluL2xvZ29zLW5vZGUtYm9vdHN0cmFwClRpbWVvdXRTdGFydFNlYz0zMG1pbgoKW0luc3RhbGxdCldhbnRlZEJ5PWxvZ29zLW5vZGUuc2VydmljZQpFT0Y=' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
att13() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c13" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att13 || { cat "$out" >&2; echo "step sd.3-unit failed before the step under test" >&2; exit 125; }

# --- step sd.5-stop
printf '%s' 'cnVudXNlciAtdSBsb2dvcyAtLSBlbnYgSE9NRT0vdmFyL2xpYi9sb2dvcy1ub2RlIGxvZ29zY3RsIGRhZW1vbiBzdG9wCmZvciBpIGluICQoc2VxIDEgNjApOyBkbyBwZ3JlcCAtdSBsb2dvcyAteCBsb2dvc19ob3N0ID4vZGV2L251bGwgfHwgYnJlYWs7IHNsZWVwIDI7IGRvbmU=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
att14() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c14" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att14 || { cat "$out" >&2; echo "step sd.5-stop failed before the step under test" >&2; exit 125; }

# --- step sd.6-enable
printf '%s' 'c3lzdGVtY3RsIGRhZW1vbi1yZWxvYWQKc3lzdGVtY3RsIGVuYWJsZSAtLW5vdyBsb2dvcy1ub2RlLnNlcnZpY2UgbG9nb3Mtbm9kZS1ib290c3RyYXAuc2VydmljZQ==' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
att15() {
  local rc fail=0
  run_as 'root' '/' 2400 "$tmp/c15" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  return "$fail"
}
att15 || { cat "$out" >&2; echo "step sd.6-enable failed before the step under test" >&2; exit 125; }

# --- step sd.7-active
printf '%s' 'c3lzdGVtY3RsIGlzLWFjdGl2ZSBsb2dvcy1ub2RlLnNlcnZpY2UgbG9nb3Mtbm9kZS1ib290c3RyYXAuc2VydmljZQpqb3VybmFsY3RsIC11IGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2UgLW4gMjA=' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
att16() {
  local rc fail=0
  run_as 'root' '/' 600 "$tmp/c16" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- 'logos-node-bootstrap: done' "$out" || fail=1
  return "$fail"
}
att16; fail=$?
cat "$out"
[ "$fail" -eq 0 ] || exit 1
exit 0
