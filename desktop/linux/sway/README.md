# yor-sway

Places Yor's floating windows on Sway. Wayland lets no program place its own windows, so this one asks Sway to, over its IPC.

| Window | What it does |
|---|---|
| Picture in Picture | Floats in the bottom right corner, 480 px on its longest side, on every workspace, and gives the keyboard back to the window it came from |
| Little Window's card | Floats in the top right corner at its own size |
| Little Window with a page | Floats in the top right corner at CraCore's `DesktopLittle.defaultSize`, or what the screen has room for: the card grows to it, and a link from another program opens at it |

Other programs' windows and Yor's main window are left alone. `src/plan.rs` decides, without I/O, and has the tests (`cargo test`). `src/main.rs` talks to Sway.
`python3 test_menu.py` tests `menu.sh`. `./test.sh` tries the browser you run in a Sway of its own, without a screen and apart from your session and your data.

## Run it

On Manjaro or Arch, with Rust, `curl` and `zstd`:

    ./run.sh

The first run downloads Yor (220 MB), checks its SHA-256, unpacks it in `~/.local/share/yor-sway` and builds the companion. It
runs no installer and needs no root. The companion stops with Sway. To remove both: delete that folder, and
`~/.config/cra`, `~/.local/share/Cra` and `~/.cache/cra` for your data.

## In the application menu

After a first `./run.sh`:

    ./menu.sh install

It writes `~/.local/share/applications/cra.desktop` and Yor's icons, for this user only. The entry starts `run.sh` from this
folder, so run it again if the folder moves. Yor is offered as a browser, for web pages and links. It sets no default, but a
type you never chose a default for can go to Yor, even if another browser opened it until now. In a folder whose path has a
space or a special character, Yor can't make itself the default browser. It leaves any file there it didn't write.
`./menu.sh uninstall` removes them: run it before deleting `~/.local/share/yor-sway`, which lists the icons. With no `cargo`,
or when the build fails, `run.sh` starts the companion already built.

## A shortcut for the Little Window

In Sway's config, with your own key and path:

    bindsym $mod+n exec /path/to/desktop/linux/sway/run.sh --little-window

It opens an empty Little Window from any program, and starts Yor if it isn't running. Ctrl+Alt+N in Yor's main window still works.

## Build it from these sources

    ./run.sh --build

The Little Window's shortcut and links from other programs need a Yor with these sources. This makes one in
`~/.local/share/yor-sway/local`, with podman or docker, and reuses the release's compiled engine. `./run.sh` then starts that one.
Quit Yor first if it is running.

A Yor you built does not update itself: pull and run `--build` again. To go back to the release, delete the `local` folder.

## Before using it every day

- Yor's release has no Google API key: Safe Browsing's lists don't download, so known phishing pages open without a warning.
- Yor builds Chromium without control-flow integrity (`is_cfi = false`), which Chrome has.
- The release updates itself. The engine is compiled on its author's computer. Settings ▸ System ▸ About ▸ Updates ▸ *Only tell me* leaves
  each update to you.
