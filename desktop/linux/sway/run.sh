#!/bin/bash
# run.sh [address | --little-window | --build]: Yor with its Sway companion, for this user only, no root. The first run fetches
# Yor's release and builds the companion; YOR_ARCHIVE=<file> takes an archive already here instead. Data is Yor's own, in
# ~/.config/cra and ~/.local/share/Cra. --little-window opens an empty Little Window. --build makes the browser from these
# sources, which every later run starts instead of the release.
set -euo pipefail

VERSION=desktop-v0.1.0-alpha.4
SHA256=ceb586b3e0f7f8c853d2a6ab91f4bdd7fbe4c9f945fc8b352df45ee0abf5b9ea
URL="https://github.com/yorbrowser/yor/releases/download/$VERSION/cra-linux-x64.tar.zst"

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
HOME_OF_YOR="${XDG_DATA_HOME:-$HOME/.local/share}/yor-sway"
REPO="$(cd "$HERE/../../.." && pwd)"
LOCAL="$HOME_OF_YOR/local"
BROWSER="$LOCAL/cra-browser"
[ -x "$BROWSER" ] || BROWSER="$HOME_OF_YOR/cra/cra-browser"
COMPANION="$HERE/target/release/yor-sway"

die() { echo "yor-sway: $*" >&2; exit 1; }

work=
cleanup() { [ -z "$work" ] || rm -rf "$work"; }
trap cleanup EXIT

workplace() { mkdir -p "$HOME_OF_YOR"; work="$(mktemp -d "$HOME_OF_YOR/.new.XXXXXX")"; }

download() {
  if [ -n "${YOR_ARCHIVE:-}" ]; then
    cp "$YOR_ARCHIVE" "$work/yor.tar.zst"
  else
    curl -fL --proto '=https' --proto-redir '=https' -o "$work/yor.tar.zst" "$URL" || die "no download"
  fi
  echo "$SHA256  $work/yor.tar.zst" | sha256sum -c --quiet - || die "the archive isn't the one expected: nothing was installed"
  tar --zstd -xf "$work/yor.tar.zst" -C "$work" --no-same-owner
}

fetch() {
  workplace
  download
  mv "$work/cra" "$HOME_OF_YOR/cra"
  cleanup
}

build_browser() {
  local engine
  engine="$("$REPO/scripts/desktop-engine.sh" id)"
  has_engine() { [ "$(cat "$1/ENGINE" 2>/dev/null)" = "$engine" ]; }
  if ! command -v podman >/dev/null; then
    command -v docker >/dev/null || die "--build needs podman or docker"
    PATH="$HERE/docker:$PATH"
  fi
  ! pgrep -u "$UID" -f "^$LOCAL/cra-browser" >/dev/null || die "quit Yor first: it runs from $LOCAL"
  workplace
  if ! has_engine "$HOME_OF_YOR/cra"; then
    download
    # menu.sh takes the menu entry and its icons from the release.
    [ -e "$HOME_OF_YOR/cra" ] || mv "$work/cra" "$HOME_OF_YOR/cra"
  fi
  [ -e "$work/cra" ] || cp -a "$HOME_OF_YOR/cra" "$work/cra"
  has_engine "$work/cra" || die "these sources need the engine $engine, and $VERSION has another: nothing was built"
  "$REPO/scripts/desktop-ui.sh" build
  "$REPO/scripts/assemble-desktop-linux.sh" "$work/cra"
  # Without a version Yor never updates itself (desktop/shell/Updates.swift): an official update would replace this build.
  rm -f "$work/cra/cra/version"
  [ ! -e "$LOCAL" ] || mv "$LOCAL" "$work/old"
  mv "$work/cra" "$LOCAL"
  echo "yor-sway: built in $LOCAL. Run run.sh to use it."
}

built() { [ -x "$COMPANION" ] && [ -z "$(find "$HERE/src" "$HERE/Cargo.toml" "$HERE/Cargo.lock" -newer "$COMPANION")" ]; }

build() {
  local cargo
  # A menu's PATH may not have rustup's folder.
  cargo="$(command -v cargo || echo "$HOME/.cargo/bin/cargo")"
  [ -x "$cargo" ] || { echo "yor-sway: no cargo" >&2; return 1; }
  "$cargo" build --release --locked --manifest-path "$HERE/Cargo.toml" --target-dir "$HERE/target" || return 1
  # Cargo leaves the program as it was when no code changed.
  touch -c "$COMPANION"
}

[ "$(uname -m)" = x86_64 ] || die "Yor is for x86-64 only"
case "${1:-}" in
  --build) build_browser; exit ;;
  --little-window)
    [ -x "$LOCAL/cra-browser" ] || die "--little-window needs a Yor made with --build"
    set -- cra-boost:little-window ;;
esac
[ -x "$BROWSER" ] || fetch
if ! built; then
  if build; then
    pkill -u "$UID" -xf "$COMPANION" || true
  else
    [ -x "$COMPANION" ] || die "the companion isn't built: it needs Rust"
    echo "yor-sway: starting the companion already built" >&2
  fi
fi

# One companion for each Sway, until that Sway ends: Yor restarts by itself after an update.
if [ -n "${SWAYSOCK:-}" ]; then
  setsid flock -w 2 -o "${XDG_RUNTIME_DIR:?}/yor-sway-$(basename "$SWAYSOCK").lock" "$COMPANION" &
fi
# Chromium names its windows after CHROME_DESKTOP, which a terminal inside another Chromium program hands down.
exec env -u CHROME_DESKTOP "$BROWSER" "$@"
