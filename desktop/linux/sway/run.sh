#!/bin/bash
# run.sh [address]: Yor with its Sway companion, for this user only, no root. The first run fetches Yor's release and builds the
# companion; YOR_ARCHIVE=<file> takes an archive already here instead. Data is Yor's own, in ~/.config/cra and
# ~/.local/share/Cra.
set -euo pipefail

VERSION=desktop-v0.1.0-alpha.4
SHA256=ceb586b3e0f7f8c853d2a6ab91f4bdd7fbe4c9f945fc8b352df45ee0abf5b9ea
URL="https://github.com/yorbrowser/yor/releases/download/$VERSION/cra-linux-x64.tar.zst"

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
HOME_OF_YOR="${XDG_DATA_HOME:-$HOME/.local/share}/yor-sway"
BROWSER="$HOME_OF_YOR/cra/cra-browser"
COMPANION="$HERE/target/release/yor-sway"

die() { echo "yor-sway: $*" >&2; exit 1; }

work=
cleanup() { [ -z "$work" ] || rm -rf "$work"; }
trap cleanup EXIT

fetch() {
  mkdir -p "$HOME_OF_YOR"
  work="$(mktemp -d "$HOME_OF_YOR/.new.XXXXXX")"
  if [ -n "${YOR_ARCHIVE:-}" ]; then
    cp "$YOR_ARCHIVE" "$work/yor.tar.zst"
  else
    curl -fL --proto '=https' --proto-redir '=https' -o "$work/yor.tar.zst" "$URL" || die "no download"
  fi
  echo "$SHA256  $work/yor.tar.zst" | sha256sum -c --quiet - || die "the archive isn't the one expected: nothing was installed"
  tar --zstd -xf "$work/yor.tar.zst" -C "$work" --no-same-owner
  mv "$work/cra" "$HOME_OF_YOR/cra"
  cleanup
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
