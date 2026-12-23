#!/bin/bash
# menu.sh install|uninstall: Yor in this user's application menu, no root. The entry starts run.sh from this folder, under the
# name Yor gives itself to the desktop (cra.desktop). It sets no default program.
set -euo pipefail

HERE="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
RELEASE="$DATA/yor-sway/cra/linux"
ENTRY="$DATA/applications/cra.desktop"
ICONS="$DATA/yor-sway/menu-icons"
MARK="X-Yor-Sway=true"
# Web pages, links and Yor's own, no PDF or image: a type listed here can become Yor's when the user has no default for it.
# about and unknown are what xdg-settings asks of a default browser: it adds a missing one in the wrong group of the entry.
TYPES="MimeType=text/html;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;x-scheme-handler/about;x-scheme-handler/unknown;x-scheme-handler/cra-boost;x-scheme-handler/ext+container;"

die() { echo "yor-sway: $*" >&2; exit 1; }

refresh() {
  ! command -v update-desktop-database >/dev/null || update-desktop-database -q "$DATA/applications" || true
  ! command -v gtk-update-icon-cache >/dev/null || gtk-update-icon-cache -q -t -f "$DATA/icons/hicolor" 2>/dev/null || true
}

# The icons this script put there, one path to a line.
ours() { [ -f "$ICONS" ] && grep -qxF "$1" "$ICONS"; }

ours_entry() { [ -f "$ENTRY" ] && [ ! -L "$ENTRY" ] && grep -qxF "$MARK" "$ENTRY"; }

install_menu() {
  [ -f "$RELEASE/cra.desktop" ] && [ -x "$HERE/target/release/yor-sway" ] || die "run $HERE/run.sh once first"
  [ ! -e "$ENTRY" ] && [ ! -L "$ENTRY" ] || ours_entry || die "$ENTRY isn't this script's: move it first"
  # What an Exec line can't quote.
  case "$HERE" in *[\"\`\$\\%]*) die "the menu can't start a program in $HERE" ;; esac

  local program="$HERE/run.sh" entry icon size to
  # xdg-settings makes no default browser of a program in quotes.
  case "$program" in *[!A-Za-z0-9_./+,:@=-]*) program="\"$program\"" ;; esac
  entry="$(sed "s|^MimeType=.*|$TYPES|" "$RELEASE/cra.desktop")"
  entry="${entry//@PROGRAM@/"$program"}"
  entry="${entry/$'\n'Name=Cra$'\n'/$'\n'Name=Yor$'\n'$MARK$'\n'}"
  grep -qxF "$MARK" <<<"$entry" || die "the release's entry isn't the one expected"
  mkdir -p "$DATA/applications"
  printf '%s\n' "$entry" >"$ENTRY"

  for icon in "$RELEASE"/icons/*.png; do
    size="$(basename "$icon" .png)"
    to="$DATA/icons/hicolor/${size}x$size/apps/cra.png"
    if [ -e "$to" ] || [ -L "$to" ]; then
      ours "$to" || continue
    else
      echo "$to" >>"$ICONS"
    fi
    install -Dm 644 "$icon" "$to"
  done
  refresh
  echo "Yor is in the applications menu."
}

uninstall_menu() {
  if [ -e "$ENTRY" ] && ! ours_entry; then
    echo "yor-sway: $ENTRY isn't this script's: it stays, with its icons" >&2
  elif [ -f "$ICONS" ]; then
    while IFS= read -r to; do rm -f "$to"; done <"$ICONS"
  fi
  ! ours_entry || rm -f "$ENTRY"
  rm -f "$ICONS"
  refresh
  echo "Yor is out of the applications menu."
}

case "${1:-}" in
  install) install_menu ;;
  uninstall) uninstall_menu ;;
  *) die "menu.sh install, or menu.sh uninstall" ;;
esac
