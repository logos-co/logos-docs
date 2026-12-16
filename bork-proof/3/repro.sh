#!/usr/bin/env bash
# Proof for step 10-online: the steps it needs, in order, then the step.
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

# --- step 5-peers
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmNhdCA+IHBlZXJzLmpzb24gPDxFT0YKewogICJpbml0aWFsX3BlZXJzIjogWwogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAwL3F1aWMtdjEvcDJwLzEyRDNLb29XRnJvdVhmbXJSNG5zTE10RTd3dTE1RG9NSjZWdG9VdEhpblJFWkN2YldIYXIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAxL3F1aWMtdjEvcDJwLzEyRDNLb29XSlJHYXU4TTFyalQ3UjVlNFlZc2dkRmhzTVgzNW5SRHRNd0NEanhRa1hBSHoiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC8zMDAyL3F1aWMtdjEvcDJwLzEyRDNLb29XUVhKYXZNRFRSc2NqYXVGU2dWQUIxVkxCNlJ6cHkydVk1U1U5VGs3OTI3dGIiLAogICAgIi9pcDQvNjUuMTA5LjUxLjM3L3VkcC81MDAwMS9xdWljLXYxL3AycC8xMkQzS29vV1NRYzdDY0d0dldEUEYxeUNiQnRoRm5RanByZkNWSG1mbU5EVXJTbXFRc1UxIgogIF0KfQpFT0Y=' | base64 -d > "$tmp/c16"; fill "$tmp/c16"
run_as 'logos' '/' 600 "$tmp/c16" || { echo "step 5-peers failed before the step under test" >&2; exit 125; }

# --- step 5-genconfig
printf '%s' 'bG9nb3NjdGwgbW9kdWxlIGxvYWQgYmxvY2tjaGFpbl9tb2R1bGUKY2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9ibG9ja2NoYWluLW1vZHVsZS10ZXN0bmV0CmxvZ29zY3RsIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgZ2VuZXJhdGVfdXNlcl9jb25maWcgQHBlZXJzLmpzb24KY2htb2QgNjAwIC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAvdmFyL2xpYi9sb2dvcy1ub2RlL2tleXN0b3JlLnlhbWw=' | base64 -d > "$tmp/c17"; fill "$tmp/c17"
run_as 'logos' '/' 600 "$tmp/c17" || { echo "step 5-genconfig failed before the step under test" >&2; exit 125; }

# --- step 5-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBzdGFydCAvdmFyL2xpYi9sb2dvcy1ub2RlL3VzZXJfY29uZmlnLnlhbWwgIiI=' | base64 -d > "$tmp/c18"; fill "$tmp/c18"
run_as 'logos' '/' 600 "$tmp/c18" || { echo "step 5-start failed before the step under test" >&2; exit 125; }

# --- step 6-isrunning
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c19"; fill "$tmp/c19"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c19" || { echo "step 6-isrunning failed before the step under test" >&2; exit 125; }

# --- step 6-start
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBsb2FkQ29uZmlnT3JEZWZhdWx0IHwganEgIi5yZXN1bHQudmFsdWUgfCBmcm9tanNvbiIgPiBzdG9yYWdlLWNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgaW5pdCBAc3RvcmFnZS1jb25maWcuanNvbgpsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c20"; fill "$tmp/c20"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c20" || { echo "step 6-start failed before the step under test" >&2; exit 125; }

# --- step 6-running
printf '%s' 'bG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmc=' | base64 -d > "$tmp/c21"; fill "$tmp/c21"
run_as 'logos' '/var/lib/logos-node/blockchain-module-testnet' 600 "$tmp/c21" || { echo "step 6-running failed before the step under test" >&2; exit 125; }

# --- step 7-config
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKY2F0ID4gY29uZmlnLmpzb24gPDxFT0YKewogICAiZW50cnlMYXllciI6ICJrZXJuZWwiLAogICAia2VybmVsQ29uZiI6IHsKICAgICAgInByZXNldCI6ICJsb2dvcy50ZXN0IiwKICAgICAgInJlbGF5IjogdHJ1ZSwKICAgICAgImxvZ0xldmVsIjogIklORk8iLAogICAgICAidGNwUG9ydCI6IDMwMzAzLAogICAgICAiZGlzY3Y1VWRwUG9ydCI6IDkwMDAsCiAgICAgICJkaXNjdjVEaXNjb3ZlcnkiOiB0cnVlLAogICAgICAibmF0IjogImV4dGlwOjxwdWJsaWMtaXA+IgogICB9Cn0KRU9G' | base64 -d > "$tmp/c22"; fill "$tmp/c22"
run_as 'logos' '/' 600 "$tmp/c22" || { echo "step 7-config failed before the step under test" >&2; exit 125; }

# --- step 7-start
printf '%s' 'Y2QgL3Zhci9saWIvbG9nb3Mtbm9kZS9kZWxpdmVyeS1tb2R1bGUKbG9nb3NjdGwgbW9kdWxlIGxvYWQgZGVsaXZlcnlfbW9kdWxlCmxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIGNyZWF0ZU5vZGUgQGNvbmZpZy5qc29uCmxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIHN0YXJ0' | base64 -d > "$tmp/c23"; fill "$tmp/c23"
run_as 'logos' '/' 900 "$tmp/c23" || { echo "step 7-start failed before the step under test" >&2; exit 125; }

# --- step 8-modules
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cyAtLWpzb24gfCBqcSAuCmxvZ29zY3RsIG1vZHVsZSBscyAtLWxvYWRlZA==' | base64 -d > "$tmp/c24"; fill "$tmp/c24"
run_as 'logos' '/' 600 "$tmp/c24" || { echo "step 8-modules failed before the step under test" >&2; exit 125; }

# --- step 9-stop-manual
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0b3A=' | base64 -d > "$tmp/c25"; fill "$tmp/c25"
run_as 'logos' '/var/lib/logos-node' 600 "$tmp/c25" || { echo "step 9-stop-manual failed before the step under test" >&2; exit 125; }

# --- step 9-unit
printf '%s' 'Y2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLnNlcnZpY2UgPDwnVU5JVCcKW1VuaXRdCkRlc2NyaXB0aW9uPUxvZ29zIG5vZGUgbWFuYWdlZCBieSBsb2dvc2N0bApBZnRlcj1uZXR3b3JrLW9ubGluZS50YXJnZXQKV2FudHM9bmV0d29yay1vbmxpbmUudGFyZ2V0CgpbU2VydmljZV0KVXNlcj1sb2dvcwpHcm91cD1sb2dvcwpXb3JraW5nRGlyZWN0b3J5PS92YXIvbGliL2xvZ29zLW5vZGUKRW52aXJvbm1lbnQ9SE9NRT0vdmFyL2xpYi9sb2dvcy1ub2RlCkVudmlyb25tZW50PUxPR09TQ1RMX0NPTkZJR19ESVI9L3Zhci9saWIvbG9nb3Mtbm9kZS8ubG9nb3NjdGwKRXhlY1N0YXJ0PS91c3IvbG9jYWwvYmluL2xvZ29zY3RsIGRhZW1vbiBzdGFydApFeGVjU3RvcD0vdXNyL2xvY2FsL2Jpbi9sb2dvc2N0bCBkYWVtb24gc3RvcApSZXN0YXJ0PWFsd2F5cwpSZXN0YXJ0U2VjPTEwClN0YW5kYXJkT3V0cHV0PWpvdXJuYWwKU3RhbmRhcmRFcnJvcj1qb3VybmFsCltJbnN0YWxsXQpXYW50ZWRCeT1tdWx0aS11c2VyLnRhcmdldApVTklUCnN5c3RlbWN0bCBkYWVtb24tcmVsb2FkCnN5c3RlbWN0bCBlbmFibGUgLS1ub3cgbG9nb3Mtbm9kZS5zZXJ2aWNl' | base64 -d > "$tmp/c26"; fill "$tmp/c26"
run_as 'root' '/' 300 "$tmp/c26" || { echo "step 9-unit failed before the step under test" >&2; exit 125; }

# --- step 9-bootstrap
printf '%s' 'Y2F0ID4gL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAgPDwnU0NSSVBUJwojIS9iaW4vYmFzaAojIExvYWQgYW5kIHN0YXJ0IHRoZSBCbG9ja2NoYWluLCBTdG9yYWdlIGFuZCBEZWxpdmVyeSBtb2R1bGVzIGFmdGVyIGxvZ29zLW5vZGUuc2VydmljZSBzdGFydHMuCiMgVG9sZXJhdGVzIGFscmVhZHktbG9hZGVkIG1vZHVsZXMgYW5kIHNsb3cgc3RhcnRzLiBDb21tYW5kcyBmb2xsb3cgU3RlcHMgNS03IG9mIHRoZSBndWlkZS4KZXhwb3J0IEhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpjZCAvdmFyL2xpYi9sb2dvcy1ub2RlIHx8IGV4aXQgMQpmb3IgaSBpbiAkKHNlcSAxIDYwKTsgZG8gbG9nb3NjdGwgZGFlbW9uIHN0YXR1cyA+L2Rldi9udWxsIDI+JjEgJiYgYnJlYWs7IHNsZWVwIDU7IGRvbmUKbG9hZGVkKCkgeyBsb2dvc2N0bCBtb2R1bGUgbHMgLS1sb2FkZWQgMj4vZGV2L251bGwgfCBncmVwIC1xICJcIm5hbWVcIjpcIiQxXCIsXCJzdGF0dXNcIjpcImxvYWRlZFwiIjsgfQoKIyBCbG9ja2NoYWluIChTdGVwIDUpCmxvYWRlZCBibG9ja2NoYWluX21vZHVsZSB8fCBsb2dvc2N0bCBtb2R1bGUgbG9hZCBibG9ja2NoYWluX21vZHVsZQppZiAhIGxvZ29zY3RsIGNhbGwgYmxvY2tjaGFpbl9tb2R1bGUgZ2V0X2NyeXB0YXJjaGlhX2luZm8gMj4vZGV2L251bGwgfCBncmVwIC1xICcic3VjY2VzcyI6dHJ1ZSc7IHRoZW4KICBsb2dvc2N0bCBjYWxsIGJsb2NrY2hhaW5fbW9kdWxlIHN0YXJ0IC92YXIvbGliL2xvZ29zLW5vZGUvdXNlcl9jb25maWcueWFtbCAiIiB8fCB0cnVlCmZpCgojIFN0b3JhZ2UgKFN0ZXAgNikKZm9yIGkgaW4gJChzZXEgMSAxMCk7IGRvCiAgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpc1J1bm5pbmcgMj4vZGV2L251bGwgfCBncmVwIC1xICcicmVzdWx0Ijp0cnVlJyAmJiBicmVhawogIGxvZ29zY3RsIGNhbGwgc3RvcmFnZV9tb2R1bGUgbG9hZENvbmZpZ09yRGVmYXVsdCB8IGpxICIucmVzdWx0LnZhbHVlIHwgZnJvbWpzb24iID4gL3Zhci9saWIvbG9nb3Mtbm9kZS9zdG9yYWdlLW1vZHVsZS9zdG9yYWdlLWNvbmZpZy5qc29uCiAgbG9nb3NjdGwgY2FsbCBzdG9yYWdlX21vZHVsZSBpbml0IEAvdmFyL2xpYi9sb2dvcy1ub2RlL3N0b3JhZ2UtbW9kdWxlL3N0b3JhZ2UtY29uZmlnLmpzb24KICBsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIHN0YXJ0CiAgZm9yIGogaW4gJChzZXEgMSAzMCk7IGRvCiAgICBsb2dvc2N0bCBjYWxsIHN0b3JhZ2VfbW9kdWxlIGlzUnVubmluZyAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgJyJyZXN1bHQiOnRydWUnICYmIGJyZWFrIDIKICAgIHNsZWVwIDEwCiAgZG9uZQpkb25lCgojIERlbGl2ZXJ5IChTdGVwIDcpCmNkIC92YXIvbGliL2xvZ29zLW5vZGUvZGVsaXZlcnktbW9kdWxlIHx8IGV4aXQgMQpsb2FkZWQgZGVsaXZlcnlfbW9kdWxlIHx8IGxvZ29zY3RsIG1vZHVsZSBsb2FkIGRlbGl2ZXJ5X21vZHVsZQppZiAhIGxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIGdldE5vZGVJbmZvIElzUnVubmluZyAyPi9kZXYvbnVsbCB8IGdyZXAgLXEgJyJ2YWx1ZSI6InRydWUiJzsgdGhlbgogIGxvZ29zY3RsIGNhbGwgZGVsaXZlcnlfbW9kdWxlIGNyZWF0ZU5vZGUgQGNvbmZpZy5qc29uCiAgbG9nb3NjdGwgY2FsbCBkZWxpdmVyeV9tb2R1bGUgc3RhcnQKZmkKZXhpdCAwClNDUklQVApjaG1vZCA3NTUgL3Vzci9sb2NhbC9iaW4vbG9nb3Mtbm9kZS1ib290c3RyYXAKY2F0ID4gL2V0Yy9zeXN0ZW1kL3N5c3RlbS9sb2dvcy1ub2RlLWJvb3RzdHJhcC5zZXJ2aWNlIDw8J1VOSVQnCltVbml0XQpEZXNjcmlwdGlvbj1Mb2FkIGFuZCBzdGFydCBMb2dvcyBub2RlIG1vZHVsZXMKQWZ0ZXI9bG9nb3Mtbm9kZS5zZXJ2aWNlClJlcXVpcmVzPWxvZ29zLW5vZGUuc2VydmljZQpQYXJ0T2Y9bG9nb3Mtbm9kZS5zZXJ2aWNlCgpbU2VydmljZV0KVHlwZT1vbmVzaG90ClVzZXI9bG9nb3MKR3JvdXA9bG9nb3MKV29ya2luZ0RpcmVjdG9yeT0vdmFyL2xpYi9sb2dvcy1ub2RlCkVudmlyb25tZW50PUhPTUU9L3Zhci9saWIvbG9nb3Mtbm9kZQpFbnZpcm9ubWVudD1MT0dPU0NUTF9DT05GSUdfRElSPS92YXIvbGliL2xvZ29zLW5vZGUvLmxvZ29zY3RsCkV4ZWNTdGFydD0vdXNyL2xvY2FsL2Jpbi9sb2dvcy1ub2RlLWJvb3RzdHJhcApUaW1lb3V0U3RhcnRTZWM9MzBtaW4KCltJbnN0YWxsXQpXYW50ZWRCeT1sb2dvcy1ub2RlLnNlcnZpY2UKVU5JVApzeXN0ZW1jdGwgZGFlbW9uLXJlbG9hZApzeXN0ZW1jdGwgZW5hYmxlIGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2UKc3lzdGVtY3RsIHN0YXJ0IGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2UKc3lzdGVtY3RsIHNob3cgLXAgUmVzdWx0IGxvZ29zLW5vZGUtYm9vdHN0cmFwLnNlcnZpY2U=' | base64 -d > "$tmp/c27"; fill "$tmp/c27"
run_as 'root' '/' 2100 "$tmp/c27" || { echo "step 9-bootstrap failed before the step under test" >&2; exit 125; }

# --- step 9-loaded
printf '%s' 'bG9nb3NjdGwgZGFlbW9uIHN0YXR1cyAtLWpzb24gfCBqcSAtYyAubW9kdWxlc19zdW1tYXJ5' | base64 -d > "$tmp/c28"; fill "$tmp/c28"
run_as 'logos' '/' 600 "$tmp/c28" || { echo "step 9-loaded failed before the step under test" >&2; exit 125; }

# --- step 10-online
printf '%s' 'bG9nb3NjdGwgY2FsbCBibG9ja2NoYWluX21vZHVsZSBnZXRfY3J5cHRhcmNoaWFfaW5mbyB8IGpxIC1yIC5yZXN1bHQudmFsdWUgfCBqcSAu' | base64 -d > "$tmp/c29"; fill "$tmp/c29"
out="$tmp/out"; fail=0
run_as 'logos' '/' 600 "$tmp/c29" > "$out"; rc=$?
cat "$out"
[ "$rc" -eq 0 ] || fail=1
grep -qF -- '"mode": "Online"' "$out" || fail=1
exit "$fail"
