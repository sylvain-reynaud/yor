# yor-sway

Places Yor's floating windows on Sway. Wayland lets no program place its own windows, so this one asks Sway to, over its IPC.

| Window | What it does |
|---|---|
| Picture in Picture | Floats in the top right corner, on every workspace, and gives the keyboard back to the window it came from |
| Little Window's card | Floats in the top right corner at its own size |
| Little Window with a page | Grows to CraCore's `DesktopLittle.defaultSize`, or what the screen has room for |

Other programs' windows and Yor's main window are left alone.

## Run it

    cargo build --release
    ./target/release/yor-sway

To start it with Sway, in `~/.config/sway/config`:

    exec /path/to/yor-sway

## Not there yet

- A Little Window opened by a link from another program stays tiled: Sway sees nothing that tells it from the main window.
- No shortcut opens an empty Little Window from another program.

`src/plan.rs` decides, without I/O, and has the tests (`cargo test`). `src/main.rs` talks to Sway.
