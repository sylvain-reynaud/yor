//! Decides which Sway commands a window event calls for. No I/O here.

use std::collections::{HashMap, HashSet};

pub const APP_ID: &str = "cra";
const CARD_SIZE: (i32, i32) = (490, 329);
/// CraCore's DesktopLittle.defaultSize.
const LITTLE_SIZE: (i32, i32) = (1400, 900);
const EMPTY_PAGE: &str = "about:blank";
const LITTLE_MARGIN: i32 = 20;
const PICTURE_MARGIN: i32 = 10;
/// A picture's longest side.
const PICTURE_SIDE: i32 = 480;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Area {
    pub x: i32,
    pub y: i32,
    pub width: i32,
    pub height: i32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Action {
    Run(String),
    Place { id: i64, at: Area },
}

pub fn place_command(id: i64, at: Area) -> String {
    let Area {
        x,
        y,
        width,
        height,
    } = at;
    format!(
        "[con_id={id}] resize set width {width} px height {height} px, move absolute position {x} px {y} px"
    )
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Change {
    New,
    Focus,
    Title,
    Close,
}

#[derive(Clone, Debug)]
pub struct Window {
    pub id: i64,
    pub pid: i32,
    pub app_id: String,
    /// The size the application asked for.
    pub natural: (i32, i32),
    pub title: String,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Main,
    Card,
    Little,
    Picture,
}

#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct State {
    pids: HashSet<i32>,
    kinds: HashMap<i64, Kind>,
    focused: Option<i64>,
    /// Pictures whose first focus goes back to the window it was taken from.
    unsettled: HashSet<i64>,
}

fn kind_of(state: &State, window: &Window) -> Option<Kind> {
    if window.app_id == APP_ID {
        Some(if window.natural == CARD_SIZE {
            Kind::Card
        } else {
            Kind::Main
        })
    } else if window.app_id.is_empty() && state.pids.contains(&window.pid) {
        Some(Kind::Picture)
    } else {
        None
    }
}

#[derive(Clone, Copy)]
enum Corner {
    TopRight,
    BottomRight,
}

/// The video's proportions, no larger than what it asked for.
fn picture_size((width, height): (i32, i32)) -> (i32, i32) {
    let longest = width.max(height);
    if longest <= PICTURE_SIDE {
        (width, height)
    } else {
        (
            width * PICTURE_SIDE / longest,
            height * PICTURE_SIDE / longest,
        )
    }
}

/// In that corner, no larger than its screen.
fn place(id: i64, area: Area, corner: Corner, size: (i32, i32), margin: i32) -> Action {
    let width = size.0.min(area.width - 2 * margin);
    let height = size.1.min(area.height - 2 * margin);
    let at = Area {
        x: area.x + area.width - width - margin,
        y: match corner {
            Corner::TopRight => area.y + margin,
            Corner::BottomRight => area.y + area.height - height - margin,
        },
        width,
        height,
    };
    Action::Place { id, at }
}

/// The windows already open: known from now on, and left where they are.
pub fn learn(windows: &[Window], focused: Option<i64>) -> State {
    let pids = windows
        .iter()
        .filter(|w| w.app_id == APP_ID)
        .map(|w| w.pid)
        .collect();
    let known = State {
        pids,
        focused,
        ..State::default()
    };
    let kinds = windows
        .iter()
        .filter_map(|w| Some((w.id, kind_of(&known, w)?)))
        .collect();
    State { kinds, ..known }
}

pub fn step(mut state: State, change: Change, window: &Window, area: Area) -> (State, Vec<Action>) {
    let id = window.id;
    let actions = match change {
        Change::New => {
            let kind = kind_of(&state, window);
            if let Some(kind) = kind {
                state.kinds.insert(id, kind);
            }
            if window.app_id == APP_ID {
                state.pids.insert(window.pid);
            }
            match kind {
                Some(Kind::Card) => vec![
                    Action::Run(format!("[con_id={id}] floating enable, border none")),
                    place(id, area, Corner::TopRight, window.natural, LITTLE_MARGIN),
                ],
                Some(Kind::Picture) => {
                    state.unsettled.insert(id);
                    vec![
                        Action::Run(format!(
                            "[con_id={id}] floating enable, border none, sticky enable"
                        )),
                        place(
                            id,
                            area,
                            Corner::BottomRight,
                            picture_size(window.natural),
                            PICTURE_MARGIN,
                        ),
                    ]
                }
                Some(Kind::Main | Kind::Little) | None => vec![],
            }
        }
        Change::Focus if state.unsettled.remove(&id) => state
            .focused
            .map(|back| Action::Run(format!("[con_id={back}] focus")))
            .into_iter()
            .collect(),
        Change::Focus => {
            state.focused = Some(id);
            vec![]
        }
        Change::Title
            if state.kinds.get(&id) == Some(&Kind::Card)
                && !window.title.starts_with(EMPTY_PAGE) =>
        {
            state.kinds.insert(id, Kind::Little);
            vec![place(
                id,
                area,
                Corner::TopRight,
                LITTLE_SIZE,
                LITTLE_MARGIN,
            )]
        }
        Change::Title => vec![],
        Change::Close => {
            state.kinds.remove(&id);
            state.unsettled.remove(&id);
            if state.focused == Some(id) {
                state.focused = None;
            }
            vec![]
        }
    };
    (state, actions)
}

#[cfg(test)]
mod tests {
    use super::*;

    const AREA: Area = Area {
        x: 1920,
        y: 30,
        width: 1600,
        height: 970,
    };

    fn window(id: i64, app_id: &str, natural: (i32, i32)) -> Window {
        Window {
            id,
            pid: 7,
            app_id: app_id.into(),
            natural,
            title: String::new(),
        }
    }

    fn said(actions: Vec<Action>) -> Vec<String> {
        actions
            .into_iter()
            .map(|a| match a {
                Action::Run(c) => c,
                Action::Place { id, at } => place_command(id, at),
            })
            .collect()
    }

    fn run(events: &[(Change, Window)]) -> Vec<Vec<String>> {
        events
            .iter()
            .fold(
                (State::default(), vec![]),
                |(state, mut all), (change, w)| {
                    let (state, actions) = step(state, *change, w, AREA);
                    all.push(said(actions));
                    (state, all)
                },
            )
            .1
    }

    #[test]
    fn the_main_window_stays_tiled() {
        assert_eq!(
            run(&[(Change::New, window(1, "cra", (1572, 962)))]),
            [Vec::<String>::new()]
        );
    }

    #[test]
    fn the_card_floats_in_the_top_right_corner_of_its_screen() {
        let all = run(&[(Change::New, window(2, "cra", CARD_SIZE))]);
        assert_eq!(
            all[0],
            [
                "[con_id=2] floating enable, border none",
                "[con_id=2] resize set width 490 px height 329 px, move absolute position 3010 px 50 px"
            ]
        );
    }

    #[test]
    fn the_card_grows_once_with_its_first_page() {
        let titled = |title: &str| Window {
            title: title.into(),
            ..window(2, "cra", CARD_SIZE)
        };
        let all = run(&[
            (Change::New, titled("")),
            (Change::Title, titled("about:blank - Cra")),
            (Change::Title, titled("Page - Cra")),
            (Change::Title, titled("Next - Cra")),
        ]);
        assert!(all[1].is_empty());
        assert_eq!(
            all[2],
            [
                "[con_id=2] resize set width 1400 px height 900 px, move absolute position 2100 px 50 px"
            ]
        );
        assert!(all[3].is_empty());
    }

    #[test]
    fn a_window_never_leaves_a_small_screen() {
        let small = Area {
            x: 0,
            y: 0,
            width: 400,
            height: 300,
        };
        let commands = said(
            step(
                State::default(),
                Change::New,
                &window(2, "cra", CARD_SIZE),
                small,
            )
            .1,
        );
        assert_eq!(
            commands[1],
            "[con_id=2] resize set width 360 px height 260 px, move absolute position 20 px 20 px"
        );
    }

    #[test]
    fn a_picture_follows_every_workspace_and_gives_the_focus_back_once() {
        let picture = window(3, "", (722, 406));
        let all = run(&[
            (Change::New, window(1, "cra", (1572, 962))),
            (Change::Focus, window(1, "cra", (1572, 962))),
            (Change::New, picture.clone()),
            (Change::Focus, picture.clone()),
            (Change::Focus, picture),
        ]);
        assert_eq!(
            all[2],
            [
                "[con_id=3] floating enable, border none, sticky enable",
                "[con_id=3] resize set width 480 px height 269 px, move absolute position 3030 px 721 px"
            ]
        );
        assert_eq!(all[3], ["[con_id=1] focus"]);
        assert!(all[4].is_empty());
    }

    #[test]
    fn a_picture_keeps_its_proportions_and_never_grows() {
        assert_eq!(picture_size((1041, 585)), (480, 269));
        assert_eq!(picture_size((585, 1041)), (269, 480));
        assert_eq!(picture_size((320, 180)), (320, 180));
    }

    #[test]
    fn a_picture_already_open_keeps_the_focus_it_is_given() {
        let picture = window(3, "", (722, 406));
        let state = learn(&[picture.clone(), window(1, "cra", (1572, 962))], Some(1));
        assert_eq!(state.kinds[&3], Kind::Picture);
        assert!(step(state, Change::Focus, &picture, AREA).1.is_empty());
    }

    #[test]
    fn other_programs_are_left_alone() {
        let same_size = window(4, "foot", CARD_SIZE);
        let unnamed = Window {
            pid: 99,
            ..window(5, "", (722, 406))
        };
        let all = run(&[
            (Change::New, window(1, "cra", (1572, 962))),
            (Change::New, same_size),
            (Change::New, unnamed),
        ]);
        assert!(all.iter().all(Vec::is_empty));
    }
}
