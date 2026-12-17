#!/usr/bin/env bash
# Proof for step sd-enable: the steps it needs, in order, then the step.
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

# --- step sd-unit
printf '%s' 'Y2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLnNlcnZpY2UgPDwnRU9GJwpbVW5pdF0KRGVzY3JpcHRpb249TG9nb3Mgbm9kZSBtYW5hZ2VkIGJ5IGxvZ29zY3RsCkFmdGVyPW5ldHdvcmstb25saW5lLnRhcmdldApXYW50cz1uZXR3b3JrLW9ubGluZS50YXJnZXQKCltTZXJ2aWNlXQpVc2VyPWxvZ29zCkdyb3VwPWxvZ29zCldvcmtpbmdEaXJlY3Rvcnk9L3Zhci9saWIvbG9nb3Mtbm9kZQpFbnZpcm9ubWVudD1IT01FPS92YXIvbGliL2xvZ29zLW5vZGUKRW52aXJvbm1lbnQ9TE9HT1NDVExfQ09ORklHX0RJUj0vdmFyL2xpYi9sb2dvcy1ub2RlLy5sb2dvc2N0bApFeGVjU3RhcnQ9L3Vzci9sb2NhbC9iaW4vbG9nb3NjdGwgZGFlbW9uIHN0YXJ0CkV4ZWNTdG9wPS91c3IvbG9jYWwvYmluL2xvZ29zY3RsIGRhZW1vbiBzdG9wClJlc3RhcnQ9YWx3YXlzClJlc3RhcnRTZWM9MTAKU3RhbmRhcmRPdXRwdXQ9am91cm5hbApTdGFuZGFyZEVycm9yPWpvdXJuYWwKW0luc3RhbGxdCldhbnRlZEJ5PW11bHRpLXVzZXIudGFyZ2V0CkVPRg==' | base64 -d > "$tmp/c0"; fill "$tmp/c0"
run_as 'root' '/' 600 "$tmp/c0" || { echo "step sd-unit failed before the step under test" >&2; exit 125; }

# --- step sd-bootstrap
printf '%s' 'Y2F0ID4gL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAgPDwnQk9PVEVPRicKIyEvYmluL2Jhc2gKIyBMb2FkIGFuZCBzdGFydCB0aGUgQmxvY2tjaGFpbiwgU3RvcmFnZSBhbmQgRGVsaXZlcnkgbW9kdWxlcyBvbmNlIHRoZQojIExvZ29zIG5vZGUgZGFlbW9uIGFuc3dlcnMuIFNhZmUgdG8gcnVuIGFnYWluOiBza2lwcyB3aGF0IGFscmVhZHkgcnVucy4Kc2V0IC11CmV4cG9ydCBIT01FPS92YXIvbGliL2xvZ29zLW5vZGUKY2QgL3Zhci9saWIvbG9nb3Mtbm9kZQpMPS91c3IvbG9jYWwvYmluL2xvZ29zY3RsCmxvZygpIHsgZWNobyAibG9nb3Mtbm9kZS1ib290c3RyYXA6ICQqIjsgfQpsb2FkZWQoKSB7ICRMIG1vZHVsZSBscyAtLWxvYWRlZCAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgIlwibmFtZVwiOlwiJDFcIixcInN0YXR1c1wiOlwibG9hZGVkXCIiOyB9Cgpmb3IgaSBpbiAkKHNlcSAxIDEyMCk7IGRvICRMIGRhZW1vbiBzdGF0dXMgPi9kZXYvbnVsbCAyPiYxICYmIGJyZWFrOyBzbGVlcCA1OyBkb25lCiRMIGRhZW1vbiBzdGF0dXMgPi9kZXYvbnVsbCAyPiYxIHx8IHsgbG9nICJkYWVtb24gbm90IGFuc3dlcmluZyI7IGV4aXQgMTsgfQpsb2cgImRhZW1vbiB1cCIKCiMgQmxvY2tjaGFpbgpsb2FkZWQgYmxvY2tjaGFpbl9tb2R1bGUgfHwgJEwgbW9kdWxlIGxvYWQgYmxvY2tjaGFpbl9tb2R1bGUKaWYgJEwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBnZXRfY3J5cHRhcmNoaWFfaW5mbyAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgJyJzdWNjZXNzIjp0cnVlJzsgdGhlbgogIGxvZyAiYmxvY2tjaGFpbiBhbHJlYWR5IHJ1bm5pbmciCmVsc2UKICAjIEFmdGVyIGEgcmVzdGFydCB0aGUgY2FsbCBjYW4gdGltZSBvdXQgb3Igc2F5ICdSUEMgY2FsbCBmYWlsZWQnIHdoaWxlCiAgIyBzdG9yZWQgYmxvY2tzIHJlcGxheTsgdGhlIG5vZGUgc3RpbGwgc3RhcnRzLgogICRMIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgc3RhcnQgL3Zhci9saWIvbG9nb3Mtbm9kZS91c2VyX2NvbmZpZy55YW1sICIiIHx8IGxvZyAiYmxvY2tjaGFpbiBzdGFydCByZXR1cm5lZCBub24temVybzsgbm9kZSBzdGlsbCBzdGFydGluZyIKZmkKCiMgU3RvcmFnZQpsb2FkZWQgc3RvcmFnZV9tb2R1bGUgfHwgJEwgbW9kdWxlIGxvYWQgc3RvcmFnZV9tb2R1bGUKaWYgISAkTCBjYWxsIHN0b3JhZ2VfbW9kdWxlIGlzUnVubmluZyAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgJyJyZXN1bHQiOnRydWUnOyB0aGVuCiAgJEwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IHwganEgIi5yZXN1bHQudmFsdWUgfCBmcm9tanNvbiIgPiAvdmFyL2xpYi9sb2dvcy1ub2RlL3N0b3JhZ2UtY29uZmlnLmpzb24KICAkTCBjYWxsIHN0b3JhZ2VfbW9kdWxlIGluaXQgQC92YXIvbGliL2xvZ29zLW5vZGUvc3RvcmFnZS1jb25maWcuanNvbgogICRMIGNhbGwgc3RvcmFnZV9tb2R1bGUgc3RhcnQKZmkKZm9yIGkgaW4gJChzZXEgMSA2MCk7IGRvCiAgJEwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgMj4vZGV2L251bGwgfCBncmVwIC1xICcicmVzdWx0Ijp0cnVlJyAmJiB7IGxvZyAic3RvcmFnZSBydW5uaW5nIjsgYnJlYWs7IH0KICBzbGVlcCA1CmRvbmUKCiMgRGVsaXZlcnkKbG9hZGVkIGRlbGl2ZXJ5X21vZHVsZSB8fCAkTCBtb2R1bGUgbG9hZCBkZWxpdmVyeV9tb2R1bGUKaWYgJEwgY2FsbCBkZWxpdmVyeV9tb2R1bGUgZ2V0Tm9kZUluZm8gSXNSdW5uaW5nIDI+L2Rldi9udWxsIHwgZ3JlcCAtcSAnInZhbHVlIjoidHJ1ZSInOyB0aGVuCiAgbG9nICJkZWxpdmVyeSBhbHJlYWR5IHJ1bm5pbmciCmVsc2UKICAkTCBjYWxsIGRlbGl2ZXJ5X21vZHVsZSBjcmVhdGVOb2RlIEAvdmFyL2xpYi9sb2dvcy1ub2RlL2RlbGl2ZXJ5LW1vZHVsZS9jb25maWcuanNvbgogICRMIGNhbGwgZGVsaXZlcnlfbW9kdWxlIHN0YXJ0CmZpCmxvZyAiZG9uZSIKQk9PVEVPRgpjaG1vZCA3NTUgL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAKY2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLWJvb3RzdHJhcC5zZXJ2aWNlIDw8J1VOSVRFT0YnCltVbml0XQpEZXNjcmlwdGlvbj1Mb2FkIGFuZCBzdGFydCB0aGUgTG9nb3Mgbm9kZSBtb2R1bGVzCkFmdGVyPWxvZ29zLW5vZGUuc2VydmljZQpSZXF1aXJlcz1sb2dvcy1ub2RlLnNlcnZpY2UKUGFydE9mPWxvZ29zLW5vZGUuc2VydmljZQoKW1NlcnZpY2VdClR5cGU9b25lc2hvdApSZW1haW5BZnRlckV4aXQ9eWVzClVzZXI9bG9nb3MKR3JvdXA9bG9nb3MKV29ya2luZ0RpcmVjdG9yeT0vdmFyL2xpYi9sb2dvcy1ub2RlCkVudmlyb25tZW50PUhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpFbnZpcm9ubWVudD1MT0dPU0NUTF9DT05GSUdfRElSPS92YXIvbGliL2xvZ29zLW5vZGUvLmxvZ29zY3RsCkV4ZWNTdGFydD0vdXNyL2xvY2FsL2Jpbi9sb2dvcy1ub2RlLWJvb3RzdHJhcApUaW1lb3V0U3RhcnRTZWM9MzBtaW4KCltJbnN0YWxsXQpXYW50ZWRCeT1sb2dvcy1ub2RlLnNlcnZpY2UKVU5JVEVPRg==' | base64 -d > "$tmp/c1"; fill "$tmp/c1"
run_as 'root' '/' 600 "$tmp/c1" || { echo "step sd-bootstrap failed before the step under test" >&2; exit 125; }

# --- step sd-enable
printf '%s' 'cnVudXNlciAtdSBsb2dvcyAtLSBlbnYgSE9NRT0vdmFyL2xpYi9sb2dvcy1ub2RlIGxvZ29zY3RsIGRhZW1vbiBzdG9wIHx8IHRydWUKZm9yIGkgaW4gJChzZXEgMSA2MCk7IGRvIHBncmVwIC11IGxvZ29zIC14IGxvZ29zX2hvc3QgPi9kZXYvbnVsbCB8fCBicmVhazsgc2xlZXAgMjsgZG9uZQpzeXN0ZW1jdGwgZGFlbW9uLXJlbG9hZApzeXN0ZW1jdGwgZW5hYmxlIC0tbm93IGxvZ29zLW5vZGUuc2VydmljZSBsb2dvcy1ub2RlLWJvb3RzdHJhcC5zZXJ2aWNlCnN5c3RlbWN0bCBpcy1hY3RpdmUgbG9nb3Mtbm9kZS5zZXJ2aWNlIGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2U=' | base64 -d > "$tmp/c2"; fill "$tmp/c2"
out="$tmp/out"; fail=0
run_as 'root' '/' 2400 "$tmp/c2" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- 'active' "$out" || fail=1
exit "$fail"
