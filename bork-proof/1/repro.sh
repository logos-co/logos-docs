#!/usr/bin/env bash
# Proof for 6.3-download: the steps it needs, in order, then the step itself.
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

# --- step 4.3-status
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cw==' | base64 -d > "$tmp/c11"; fill "$tmp/c11"
att11() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c11" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '"status":"running"' "$out" || fail=1
  return "$fail"
}
att11 || { cat "$out" >&2; echo "step 4.3-status failed before the step under test" >&2; exit 125; }

# --- step 6.1-isrunning
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
att12() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c12" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '"method":"isRunning"' "$out" || fail=1
  return "$fail"
}
att12 || { cat "$out" >&2; echo "step 6.1-isrunning failed before the step under test" >&2; exit 125; }

# --- step 6.2-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IFwKICB8IGpxICcucmVzdWx0LnZhbHVlIHwgZnJvbWpzb24gfCAuImxpc3Rlbi1wb3J0IiA9IDg1MDAnID4gL3Zhci9saWIvbG9nb3Mtbm9kZS9zdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgaW5pdCBAL3Zhci9saWIvbG9nb3Mtbm9kZS9zdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgc3RhcnQ=' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
att13() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c13" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '{"method":"start","module":"storage_module","result":true' "$out" || fail=1
  return "$fail"
}
att13 || { cat "$out" >&2; echo "step 6.2-start failed before the step under test" >&2; exit 125; }

# --- step 6.2-wait-running
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
att14() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c14" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qF -- '"result":true' "$out" || fail=1
  return "$fail"
}
poll att14 15 900 || { cat "$out" >&2; echo "step 6.2-wait-running failed before the step under test" >&2; exit 125; }

# --- step 6.3-download
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBkb3dubG9hZFRvVXJsIHpEdlpSd3prenJyWUI2c1MxclJwUkx0NGdCaGMxcFdveVRTamtmc3pmbWoxc2VhWVlMQ1pcCiAgICIkKHB3ZCkvZmFyZXdlbGwtdG8td2VzdHBoYWxpYS5wZGYiIGZhbHNlIDY1NTM2IGZhbHNlIGZhbHNl' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
att15() {
  local rc fail=0
  run_as 'logos' '/var/lib/logos-node/storage-module' 1800 "$tmp/c15" > "$out"; rc=$?
  [ "$rc" -eq 0 ] || fail=1
  grep -qE -- '(^|\n)complete\s*$' "$out" || fail=1
  return "$fail"
}
att15; fail=$?
cat "$out"
[ "$fail" -eq 0 ] || exit 1
exit 0
