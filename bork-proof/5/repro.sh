#!/usr/bin/env bash
# Proof for step sd-bootstrap: the steps it needs, in order, then the step.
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

# --- step 5.1-peers
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmNhdCA+IHBlZXJzLmpzb24gPDxFT0YKewogICJpbml0aWFsX3BlZXJzIjogWwogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAwL3F1aWMtdjEvcDJwLzEyRDNLb29XRnJvdVhmbXJSNG5zTE10RTd3dTE1RG9NSjZWdG9VdEhpblJFWkN2YldIYXIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAxL3F1aWMtdjEvcDJwLzEyRDNLb29XSlJHYXU4TTFyalQ3UjVlNFlZc2dkRmhzTVgzNW5SRHRNd0NEanhRa1hBSHoiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAyL3F1aWMtdjEvcDJwLzEyRDNLb29XUVhKYXZNRFRSc2NqYXVGU2dWQUIxVkxCNlJ6cHkydVk1U1U5VGs3OTI3dGIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC81MDAwMS9xdWljLXYxL3AycC8xMkQzS29vV1NRYzdDY0d0dldEUEYxeUNiQnRoRm5RanByZkNWSG1mbU5EVXJTbXFRc1UxIgogIF0KfQpFT0Y=' | base64 -d > "$tmp/c12"; fill "$tmp/c12"
run_as 'logos' '/' 600 "$tmp/c12" || { echo "step 5.1-peers failed before the step under test" >&2; exit 125; }

# --- step 5.2-generate
printf '%s' 'bG9nb3NjdGwgbW9kdWxlIGxvYWQgYmxvY2tjaGFpbl9tb2R1bGUKY2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmxvZ29zY3RsIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgZ2VuZXJhdGVfdXNlcl9jb25maWcgQHBlZXJzLmpzb24KY2htb2QgNjAwIC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAvdmFyL2xpYi9sb2dvcy1ub2RlL2tleXN0b3JlLnlhbWw=' | base64 -d > "$tmp/c13"; fill "$tmp/c13"
printf '%s' 'dGVzdCAtcyAvdmFyL2xpYi9sb2dvcy1ub2RlL2tleXN0b3JlLnlhbWw=' | base64 -d > "$tmp/k13"; fill "$tmp/k13"
if ! run_as 'logos' '/' 60 "$tmp/k13" >/dev/null 2>&1; then
  run_as 'logos' '/' 600 "$tmp/c13" || { echo "step 5.2-generate failed before the step under test" >&2; exit 125; }
fi

# --- step 5.3-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBzdGFydCAvdmFyL2xpYi9sb2dvcy1ub2RlL3VzZXJfY29uZmlnLnlhbWwgIiI=' | base64 -d > "$tmp/c14"; fill "$tmp/c14"
run_as 'logos' '/' 600 "$tmp/c14" || { echo "step 5.3-start failed before the step under test" >&2; exit 125; }

# --- step 7.1-delivery-config
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKY2F0ID4gY29uZmlnLmpzb24gPDxFT0YKewogICAiZW50cnlMYXllciI6ICJrZXJuZWwiLAogICAia2VybmVsQ29uZiI6IHsKICAgICAgInByZXNldCI6ICJsb2dvcy50ZXN0IiwKICAgICAgInJlbGF5IjogdHJ1ZSwKICAgICAgImxvZ0xldmVsIjogIklORk8iLAogICAgICAidGNwUG9ydCI6IDMwMzAzLAogICAgICAiZGlzY3Y1VWRwUG9ydCI6IDkwMDAsCiAgICAgICJkaXNjdjVEaXNjb3ZlcnkiOiB0cnVlLAogICAgICAibmF0IjogImV4dGlwOjxwdWJsaWMtaXA+IgogICB9Cn0KRU9G' | base64 -d > "$tmp/c15"; fill "$tmp/c15"
run_as 'logos' '/' 600 "$tmp/c15" || { echo "step 7.1-delivery-config failed before the step under test" >&2; exit 125; }

# --- step 7.2-delivery-start
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKbG9nb3NjdGwgbW9kdWxlIGxvYWQgZGVsaXZlcnlfbW9kdWxlCmxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIGNyZWF0ZU5vZGUgQGNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
run_as 'logos' '/' 900 "$tmp/c16" || { echo "step 7.2-delivery-start failed before the step under test" >&2; exit 125; }

# --- step 8.1-status
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cyAtLWpzb24gfCBqcSAuCmxvZ29zY3RsIG1vZHVsZSBscyAtLWxvYWRlZA==' | base64 -d > "$tmp/c17"; fill "$tmp/c17"
run_as 'logos' '/' 600 "$tmp/c17" || { echo "step 8.1-status failed before the step under test" >&2; exit 125; }

# --- step sd-stop-manual
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0b3A=' | base64 -d > "$tmp/c18"; fill "$tmp/c18"
run_as 'logos' '/' 600 "$tmp/c18" || { echo "step sd-stop-manual failed before the step under test" >&2; exit 125; }

# --- step sd-unit
printf '%s' 'Y2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLnNlcnZpY2UgPDwnRU9GJwpbVW5pdF0KRGVzY3JpcHRpb249TG9nb3Mgbm9kZSBtYW5hZ2VkIGJ5IGxvZ29zY3RsCkFmdGVyPW5ldHdvcmstb25saW5lLnRhcmdldApXYW50cz1uZXR3b3JrLW9ubGluZS50YXJnZXQKCltTZXJ2aWNlXQpVc2VyPWxvZ29zCkdyb3VwPWxvZ29zCldvcmtpbmdEaXJlY3Rvcnk9L3Zhci9saWIvbG9nb3Mtbm9kZQpFbnZpcm9ubWVudD1IT01FPS92YXIvbGliL2xvZ29zLW5vZGUKRW52aXJvbm1lbnQ9TE9HT1NDVExfQ09ORklHX0RJUj0vdmFyL2xpYi9sb2dvcy1ub2RlLy5sb2dvc2N0bApFeGVjU3RhcnQ9L3Vzci9sb2NhbC9iaW4vbG9nb3NjdGwgZGFlbW9uIHN0YXJ0CkV4ZWNTdG9wPS91c3IvbG9jYWwvYmluL2xvZ29zY3RsIGRhZW1vbiBzdG9wClJlc3RhcnQ9YWx3YXlzClJlc3RhcnRTZWM9MTAKU3RhbmRhcmRPdXRwdXQ9am91cm5hbApTdGFuZGFyZEVycm9yPWpvdXJuYWwKW0luc3RhbGxdCldhbnRlZEJ5PW11bHRpLXVzZXIudGFyZ2V0CkVPRgpzeXN0ZW1jdGwgZGFlbW9uLXJlbG9hZApzeXN0ZW1jdGwgZW5hYmxlIC0tbm93IGxvZ29zLW5vZGUuc2VydmljZQ==' | base64 -d > "$tmp/c19"; fill "$tmp/c19"
printf '%s' 'c3lzdGVtY3RsIGlzLWFjdGl2ZSBsb2dvcy1ub2RlLnNlcnZpY2U=' | base64 -d > "$tmp/k19"; fill "$tmp/k19"
if ! run_as 'root' '/' 60 "$tmp/k19" >/dev/null 2>&1; then
  run_as 'root' '/' 600 "$tmp/c19" || { echo "step sd-unit failed before the step under test" >&2; exit 125; }
fi

# --- step sd-bootstrap
printf '%s' 'Y2F0ID4gL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAgPDwnRU9GJwojIS9iaW4vYmFzaAojIExvYWQgYW5kIHN0YXJ0IHRoZSBCbG9ja2NoYWluLCBTdG9yYWdlIGFuZCBEZWxpdmVyeSBtb2R1bGVzIG9uY2UgdGhlIGxvZ29zY3RsIGRhZW1vbiBhbnN3ZXJzLgojIFRvbGVyYXRlcyBhbHJlYWR5LWxvYWRlZCBtb2R1bGVzIGFuZCBzbG93IHN0YXJ0cy4gUnVucyBhcyB0aGUgbG9nb3MgdXNlci4KZXhwb3J0IEhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpjZCAvdmFyL2xpYi9sb2dvcy1ub2RlCmZvciBpIGluICQoc2VxIDEgNjApOyBkbyBsb2dvc2N0bCBkYWVtb24gc3RhdHVzID4vZGV2L251bGwgMj4mMSAmJiBicmVhazsgc2xlZXAgNTsgZG9uZQpsb2dvc2N0bCBkYWVtb24gc3RhdHVzID4vZGV2L251bGwgMj4mMSB8fCBleGl0IDEKCmxvYWRlZCgpIHsgbG9nb3NjdGwgbW9kdWxlIGxzIC0tbG9hZGVkIHwganEgLWUgLS1hcmcgbSAiJDEiICdhbnkoLltdOyAubmFtZT09JG0pJyA+L2Rldi9udWxsOyB9CgojIEJsb2NrY2hhaW46IGR1cmluZyB0aGUgYmxvY2sgcmVwbGF5LCBzdGFydCBjYW4gcmV0dXJuICJSUEMgY2FsbCBmYWlsZWQiOyB0aGUgbm9kZSBzdGlsbCBzdGFydHMuCmxvYWRlZCBibG9ja2NoYWluX21vZHVsZSB8fCBsb2dvc2N0bCBtb2R1bGUgbG9hZCBibG9ja2NoYWluX21vZHVsZQpsb2dvc2N0bCBjYWxsIGJsb2NrY2hhaW5fbW9kdWxlIHN0YXJ0IC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAiIiB8fCB0cnVlCgojIFN0b3JhZ2UKZm9yIGkgaW4gJChzZXEgMSAzMCk7IGRvCiAgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgfCBqcSAtZSAnLnJlc3VsdCA9PSB0cnVlJyA+L2Rldi9udWxsICYmIGJyZWFrCiAgaWYgWyAiJGkiID0gMSBdOyB0aGVuCiAgICBsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIGxvYWRDb25maWdPckRlZmF1bHQgfCBqcSAiLnJlc3VsdC52YWx1ZSB8IGZyb21qc29uIiA+IC92YXIvbGliL2xvZ29zLW5vZGUvc3RvcmFnZS1tb2R1bGUvc3RvcmFnZS1jb25maWcuanNvbgogICAgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpbml0IEAvdmFyL2xpYi9sb2dvcy1ub2RlL3N0b3JhZ2UtbW9kdWxlL3N0b3JhZ2UtY29uZmlnLmpzb24gfHwgdHJ1ZQogICAgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBzdGFydCB8fCB0cnVlCiAgZmkKICBzbGVlcCAxMApkb25lCgojIERlbGl2ZXJ5CmNkIC92YXIvbGliL2xvZ29zLW5vZGUvZGVsaXZlcnktbW9kdWxlCmxvYWRlZCBkZWxpdmVyeV9tb2R1bGUgfHwgbG9nb3NjdGwgbW9kdWxlIGxvYWQgZGVsaXZlcnlfbW9kdWxlCmlmICEgbG9nb3NjdGwgY2FsbCBkZWxpdmVyeV9tb2R1bGUgZ2V0Tm9kZUluZm8gSXNSdW5uaW5nIHwganEgLWUgJy5yZXN1bHQudmFsdWUgPT0gInRydWUiJyA+L2Rldi9udWxsOyB0aGVuCiAgbG9nb3NjdGwgY2FsbCBkZWxpdmVyeV9tb2R1bGUgY3JlYXRlTm9kZSBAY29uZmlnLmpzb24gfHwgdHJ1ZQogIGxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIHN0YXJ0IHx8IHRydWUKZmkKZXhpdCAwCkVPRgpjaG1vZCA3NTUgL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAKY2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLWJvb3RzdHJhcC5zZXJ2aWNlIDw8J0VPRicKW1VuaXRdCkRlc2NyaXB0aW9uPUxvYWQgYW5kIHN0YXJ0IHRoZSBMb2dvcyBub2RlIG1vZHVsZXMKQWZ0ZXI9bG9nb3Mtbm9kZS5zZXJ2aWNlClJlcXVpcmVzPWxvZ29zLW5vZGUuc2VydmljZQpQYXJ0T2Y9bG9nb3Mtbm9kZS5zZXJ2aWNlCgpbU2VydmljZV0KVHlwZT1vbmVzaG90ClVzZXI9bG9nb3MKR3JvdXA9bG9nb3MKV29ya2luZ0RpcmVjdG9yeT0vdmFyL2xpYi9sb2dvcy1ub2RlCkVudmlyb25tZW50PUhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpFeGVjU3RhcnQ9L3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAKVGltZW91dFN0YXJ0U2VjPTMwbWluCgpbSW5zdGFsbF0KV2FudGVkQnk9bG9nb3Mtbm9kZS5zZXJ2aWNlCkVPRgpzeXN0ZW1jdGwgZGFlbW9uLXJlbG9hZApzeXN0ZW1jdGwgZW5hYmxlIGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2UKc3lzdGVtY3RsIHN0YXJ0IGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2U=' | base64 -d > "$tmp/c20"; fill "$tmp/c20"
out="$tmp/out"; fail=0
run_as 'root' '/' 2100 "$tmp/c20" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1

exit "$fail"
