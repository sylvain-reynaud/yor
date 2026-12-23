#!/bin/bash
# test.sh [browser folder] [result folder]: run.sh in a Sway of its own, without a screen: the Little Window's shortcut and a
# link from another program, on two outputs. The browser is run.sh's own by default; the result folder (default: a new one)
# keeps the pictures and the logs. In bwrap, with its own home, network and processes, so nothing of yours is read or stopped.
# Needs sway, bwrap, foot, grim, jq and python3.
set -euo pipefail
HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
REPO="$(cd "$HERE/../../.." && pwd)"
PORT=8765

outside() {
  local ours="${XDG_DATA_HOME:-$HOME/.local/share}/yor-sway" browser work
  browser="${1:-$ours/local}"
  [ -n "${1:-}" ] || [ -x "$browser/cra-browser" ] || browser="$ours/cra"
  [ -x "$browser/cra-browser" ] || { echo "no browser in $browser: run run.sh first" >&2; exit 2; }
  browser="$(cd "$browser" && pwd)"
  work="${2:-$(mktemp -d)}"; mkdir -p "$work"; work="$(cd "$work" && pwd)"
  [ -z "$(ls -A "$work")" ] || { echo "$work is not empty: the test starts from nothing" >&2; exit 2; }
  echo "$browser"; echo "$work"
  cargo build --quiet --release --locked --manifest-path "$HERE/Cargo.toml" --target-dir "$HERE/target"
  mkdir -p "$work"/home/.local/share/{Cra,yor-sway/local} "$work/site"; mkdir -m 700 "$work/run"
  echo '{"hasSeenImportPrompt": true}' > "$work/home/.local/share/Cra/settings.json"
  # Chromium's own sandbox doesn't start inside bwrap's.
  printf '#!/bin/sh\nexec /browser/cra-browser --no-sandbox "$@"\n' > "$work/home/.local/share/yor-sway/local/cra-browser"
  chmod +x "$work/home/.local/share/yor-sway/local/cra-browser"
  cat > "$work/site/index.html" <<'PAGE'
<!doctype html><title>Proof</title><body style="margin:0;background:#ffe9d0;font:60px sans-serif"><p id=size></p>
<script>(onresize = () => { size.textContent = `${innerWidth} x ${innerHeight}`; fetch(`/size?${innerWidth}x${innerHeight}`); })()</script>
PAGE
  exec bwrap --unshare-all --die-with-parent --new-session --clearenv --setenv PATH /usr/bin --setenv LANG C.UTF-8 --setenv XDG_SESSION_TYPE wayland \
    --setenv HOME /proof/home --setenv XDG_RUNTIME_DIR /proof/run --ro-bind /usr /usr --ro-bind /etc /etc --ro-bind /sys /sys \
    --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib /lib64 --proc /proc --dev /dev --tmpfs /tmp --tmpfs /run \
    --ro-bind "$REPO" "$REPO" --ro-bind "$browser" /browser --bind "$work" /proof --chdir / bash "$HERE/test.sh" --inside
}

failed=0
no() { echo "FAILED: $1"; failed=1; }

windows() {
  swaymsg -t get_tree | jq -c '[recurse(.nodes[]?, .floating_nodes[]?) | select(.pid) | {id, app_id, name, focused, tiled: (.type == "con"),
    at: [.rect.x, .rect.y, .rect.width, .rect.height], natural: [.geometry.width, .geometry.height]}]'
}

# expect <what> <jq on the windows>: true within 15 s, and still a second later.
expect() {
  local now
  for _ in {1..75}; do
    now="$(windows)"
    if jq -e "$2" <<< "$now" >/dev/null; then
      sleep 1; now="$(windows)"
      if jq -e "$2" <<< "$now" >/dev/null; then echo "ok: $1"; return; fi
    fi
    sleep 0.2
  done
  no "$1"; jq -c '.[]' <<< "$now"
}

picture() { grim -o "$output" "/proof/$output-$1.png"; }
yor() { swaymsg -q exec "'$HERE/run.sh' $*"; }
# Another program has the keyboard, and Yor no floating window.
elsewhere() {
  local floats='[.[] | select(.app_id == "cra" and (.tiled | not)) | .id]'
  for _ in {1..50}; do
    [ "$(windows | jq -c "$floats")" != "[]" ] || break
    windows | jq "$floats[]" | while read -r id; do swaymsg -q "[con_id=$id] kill" || true; done
    sleep 0.2
  done
  swaymsg -q '[app_id=foot] focus'; sleep 0.5
}

inside() {
  cat > /tmp/config <<EOS
xwayland disable
output HEADLESS-1 mode --custom 3440x1440 scale 1 position 0 0
output HEADLESS-2 mode --custom 3840x2400 scale 2 position 760 1440
workspace 1 output HEADLESS-1
workspace 2 output HEADLESS-2
EOS
  WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman sway -c /tmp/config > /proof/sway.log 2>&1 &
  for _ in {1..50}; do SWAYSOCK="$(find /proof/run -name 'sway-ipc.*')"; [ -z "$SWAYSOCK" ] || break; sleep 0.1; done
  export SWAYSOCK WAYLAND_DISPLAY=wayland-1
  swaymsg -q create_output
  python3 -m http.server --bind 127.0.0.1 -d /proof/site "$PORT" >> /proof/site.log 2>&1 &
  screen HEADLESS-1 1 0 0 3440
  screen HEADLESS-2 2 760 1440 1920
  exit "$failed"
}

# screen <output> <workspace> <x> <y> <width>
screen() {
  output="$1"
  local right=$(($3 + $5 - 20)) top=$(($4 + 20)) n tabs page
  local card="[$((right - 490)),$top,490,329]" little="[$((right - 1400)),$top,1400,900]"
  local tiled='[.[] | select(.app_id == "cra" and .tiled)] | length' floats='[.[] | select(.app_id == "cra" and (.tiled | not))]'
  swaymsg -q "workspace $2, exec foot cat"
  expect "$output: another program is open" 'any(.[]; .app_id == "foot" and .focused)'

  yor --little-window
  expect "$output: Yor starts with the card at $card, over one tiled window" "($floats | map(.at) == [$card]) and ($tiled) == 1"
  picture 1-start

  # Several times: a size the window was first given can come back late.
  for n in {1..5}; do
    elsewhere; yor --little-window
    expect "$output: Yor running, card $n is at $card with the focus" "$floats | map([.at, .focused]) == [[$card, true]]"
    [ "$failed" = 0 ] || break
  done
  picture 2-card

  for n in {1..5}; do
    elsewhere; : > /proof/site.log; yor "http://127.0.0.1:$PORT/"
    expect "$output: link $n is at $little with the focus, the main window still tiled" "($floats | map([.at, .focused]) == [[$little, true]]) and ($tiled) == 1"
    [ "$failed" = 0 ] || break
  done
  page="$(grep -oE 'size\?[0-9x]+' /proof/site.log | tail -1)"
  if [ "$page" = "size?1398x853" ]; then echo "ok: $output: its page is laid out at ${page#*\?}"; else no "$output: its page is laid out at ${page#*\?}, not 1398x853"; fi
  picture 3-link

  elsewhere; yor --new-window
  expect "$output: a new window is tiled" "($floats == []) and ($tiled) == 2"
  picture 4-window

  swaymsg -q "[con_id=$(windows | jq '.[] | select(.app_id == "cra" and .focused) | .id')] kill"
  expect "$output: and closes" "($tiled) == 1"
  pkill -x cra-browser; swaymsg -q '[app_id=foot] kill'
  expect "$output: everything is closed" 'length == 0'
  tabs="$(jq -c '[.items[].data.tab._0.url // empty]' "$HOME/.local/share/Cra/sidebar.json")"
  if [ "$tabs" = "[]" ]; then echo "ok: $output: Yor kept no tab of all that"; else no "$output: Yor kept the tabs $tabs"; fi
}

if [ "${1:-}" = --inside ]; then inside; else outside "$@"; fi
