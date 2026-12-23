mod plan;

use plan::{
    Action, Area, Change, PLACE_PAUSE, Settling, Window, focus_command, learn, place_command,
    settle, step,
};
use std::collections::HashMap;
use std::io::Write;
use std::os::unix::net::UnixStream;
use std::thread::{JoinHandle, sleep, spawn};
use swayipc::{Connection, Event, EventType, Fallible, Node, NodeType, WindowChange, Workspace};

/// swayipc looks at I3SOCK before SWAYSOCK, which would pick the outer Sway from inside a nested one.
fn connect() -> Fallible<Connection> {
    match std::env::var_os("SWAYSOCK") {
        Some(path) => Ok(Connection::from(UnixStream::connect(path)?)),
        None => Connection::new(),
    }
}

const PLACE_TRIES: u32 = 75;

fn change_of(change: WindowChange) -> Option<Change> {
    match change {
        WindowChange::New => Some(Change::New),
        WindowChange::Focus => Some(Change::Focus),
        WindowChange::Title => Some(Change::Title),
        WindowChange::Close => Some(Change::Close),
        _ => None,
    }
}

fn window_of(node: &Node) -> Window {
    Window {
        id: node.id,
        pid: node.pid.unwrap_or_default(),
        app_id: node.app_id.clone().unwrap_or_default(),
        natural: (node.geometry.width, node.geometry.height),
        title: node.name.clone().unwrap_or_default(),
    }
}

fn area_of(workspace: &Workspace) -> Area {
    Area {
        x: workspace.rect.x,
        y: workspace.rect.y,
        width: workspace.rect.width,
        height: workspace.rect.height,
    }
}

fn workspace_name(tree: &Node, id: i64) -> Option<&str> {
    if tree.node_type == NodeType::Workspace {
        let holds = open_windows(tree).into_iter().any(|n| n.id == id);
        return tree.name.as_deref().filter(|_| holds);
    }
    tree.nodes.iter().find_map(|n| workspace_name(n, id))
}

/// The one the window is in, or the focused one.
fn workspace_of(sway: &mut Connection, id: i64) -> Fallible<Option<Workspace>> {
    let tree = sway.get_tree()?;
    let name = workspace_name(&tree, id);
    let (own, others): (Vec<_>, Vec<_>) = sway
        .get_workspaces()?
        .into_iter()
        .partition(|w| Some(w.name.as_str()) == name);
    Ok(own
        .into_iter()
        .next()
        .or_else(|| others.into_iter().find(|w| w.focused)))
}

fn open_windows(node: &Node) -> Vec<&Node> {
    let own = node.pid.map(|_| node);
    own.into_iter()
        .chain(
            node.nodes
                .iter()
                .chain(&node.floating_nodes)
                .flat_map(open_windows),
        )
        .collect()
}

fn run(sway: &mut Connection, command: &str) -> Fallible<()> {
    for error in sway
        .run_command(command)?
        .into_iter()
        .filter_map(Result::err)
    {
        // The terminal it was started from may be closed.
        let _ = writeln!(std::io::stderr(), "{command}: {error}");
    }
    Ok(())
}

fn has_focus(tree: &Node, id: i64) -> bool {
    open_windows(tree)
        .into_iter()
        .any(|n| n.id == id && n.focused)
}

fn is_at(tree: &Node, id: i64, at: Area) -> bool {
    open_windows(tree)
        .into_iter()
        .find(|n| n.id == id)
        .is_none_or(|n| {
            (n.rect.x, n.rect.y, n.rect.width, n.rect.height) == (at.x, at.y, at.width, at.height)
        })
}

fn place(sway: &mut Connection, id: i64, at: Area) -> Fallible<()> {
    let mut steady = 0;
    for _ in 0..PLACE_TRIES {
        match settle(steady, is_at(&sway.get_tree()?, id, at)) {
            Settling::Done => break,
            Settling::Steady(n) => steady = n,
            Settling::Again => {
                steady = 0;
                let hidden = workspace_of(sway, id)?.filter(|w| !w.visible);
                let hidden = hidden.as_ref().map(|w| w.name.as_str());
                run(sway, &place_command(id, at, hidden))?;
            }
        }
        sleep(PLACE_PAUSE);
    }
    Ok(())
}

/// Beside the events. A window's places follow one another: the last one asked for wins.
fn place_beside(before: Option<JoinHandle<()>>, id: i64, at: Area) -> JoinHandle<()> {
    spawn(move || {
        if let Some(before) = before {
            let _ = before.join();
        }
        if let Err(error) = connect().and_then(|mut sway| place(&mut sway, id, at)) {
            eprintln!("placing {id}: {error}");
        }
    })
}

fn main() -> Fallible<()> {
    let mut sway = connect()?;
    let events = connect()?.subscribe([EventType::Window])?;
    let tree = sway.get_tree()?;
    let open = open_windows(&tree);
    let focused = open.iter().find(|node| node.focused).map(|node| node.id);
    let mut state = learn(
        &open.into_iter().map(window_of).collect::<Vec<_>>(),
        focused,
    );
    let mut placing = HashMap::new();
    for event in events {
        let Event::Window(event) = event? else {
            continue;
        };
        let Some(change) = change_of(event.change) else {
            continue;
        };
        let Some(workspace) = workspace_of(&mut sway, event.container.id)? else {
            continue;
        };
        let (next, actions) = step(
            state,
            change,
            &window_of(&event.container),
            area_of(&workspace),
        );
        state = next;
        for action in actions {
            match action {
                Action::Run(command) => run(&mut sway, &command)?,
                Action::GiveBack { from, to } => {
                    let shown = workspace_of(&mut sway, to)?.is_some_and(|w| w.visible);
                    if shown && has_focus(&sway.get_tree()?, from) {
                        run(&mut sway, &focus_command(to))?;
                    }
                }
                Action::Place { id, at } => {
                    let before = placing.remove(&id);
                    placing.insert(id, place_beside(before, id, at));
                }
            }
        }
    }
    Ok(())
}
