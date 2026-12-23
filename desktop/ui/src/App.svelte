<script lang="ts">
  import { popupButton } from "./extensionPopup";
  import { t } from "./l10n";
  import { untrack } from "svelte";
  import { fade } from "svelte/transition";
  import BoostEditor from "./BoostEditor.svelte";
  import { boost, look as boostLook, pickMenu } from "./boosts";
  import CommandBar from "./CommandBar.svelte";
  import Easel from "./Easel.svelte";
  import { shrunk, small } from "./easels";
  import Elsewhere from "./Elsewhere.svelte";
  import type { PaneState, BoostPick, Command, Host, LibraryState, Row, ShellState, IconOf, WheelTold, WindowTold } from "./host";
  import { held, rightAlt, shellKey } from "./keys";
  import Library from "./Library.svelte";
  import Little from "./Little.svelte";
  import { libraryWidth, pageWidth } from "./library";
  import { variables } from "./look";
  import Lights from "./Lights.svelte";
  import Home from "./Home.svelte";
  import IconPicker from "./IconPicker.svelte";
  import { icons } from "./icons.svelte";
  import Menu from "./Menu.svelte";
  import MediaPreview from "./MediaPreview.svelte";
  import { shareMenu, type MenuItem } from "./menus";
  import { fingers, lifted } from "./touch";
  import { moves, sidebarEase, sidebarMs, spaceMs } from "./motion";
  import { Pager } from "./pager.svelte";
  import { colours as coloursOf } from "./palette";
  import Navigation from "./Navigation.svelte";
  import NewSpace from "./NewSpace.svelte";
  import Peek from "./Peek.svelte";
  import { allBut, around as cut, cardIn, look as peekLook, popAt, standing, standingMs, stands } from "./peek";
  import { settling, settlingSpeed, underAlpha } from "./swipe";
  import Switcher from "./Switcher.svelte";
  import Capture from "./Capture.svelte";
  import PageOver from "./PageOver.svelte";
  import Portrait from "./Portrait.svelte";
  import { over as pageOver } from "./pages.svelte";
  import Panes from "./Panes.svelte";
  import { drag, endDrag } from "./TabRow.svelte";
  import Dialog from "./Dialog.svelte";
  import Permission from "./Permission.svelte";
  import Essentials from "./Essentials.svelte";
  import ShareCra from "./ShareCra.svelte";
  import LoadingBar from "./LoadingBar.svelte";
  import ProfileDialog from "./ProfileDialog.svelte";
  import DeveloperExtensions from "./DeveloperExtensions.svelte";
  import SiteControls from "./SiteControls.svelte";
  import { barHeight } from "./toolbar";
  import NotifyMe from "./NotifyMe.svelte";
  import Import from "./Import.svelte";
  import Settings from "./Settings.svelte";
  import FolderPreview from "./FolderPreview.svelte";
  import SitePreview from "./SitePreview.svelte";
  import TabCard from "./TabCard.svelte";
  import ThemeEditor from "./ThemeEditor.svelte";
  import Update from "./Update.svelte";
  import DownloadFlight from "./DownloadFlight.svelte";
  import Tips from "./Tips.svelte";
  import ZapShelf from "./ZapShelf.svelte";
  import Sidebar from "./Sidebar.svelte";
  import WindowButtons from "./WindowButtons.svelte";

  let { host }: { host: Host } = $props();
  let shell = $state.raw<ShellState>();
  let menu = $state.raw<{ items: MenuItem[]; x: number; y: number; up?: boolean; end?: boolean }>();
  /** The picture of Library ▸ Media that is open, and where its tile was. */
  let media = $state.raw<{ path: string; from: DOMRect }>();
  /** Change Space Icon… and a split's: the picker points at that icon. */
  let picking = $state.raw<{ id: string; x: number; y: number; up: boolean }>();
  function pickIcon({ id, at }: { id: string; at: string }) {
    const box = document.querySelector(`[data-icon="${at} ${id}"]`)?.getBoundingClientRect();
    if (box) picking = { id, x: box.x + box.width / 2, y: at === "dock" ? box.y : box.bottom, up: at === "dock" };
  }
  const picked = $derived.by((): { icon: IconOf; kind: "space" | "split" | "folder" | "tab"; group?: "logo" | "folder" | "picked" } | undefined => {
    const space = picking && shell?.spaces.find((s) => s.id === picking!.id);
    if (space) return { icon: space, kind: "space" };
    const all = (rows: Row[]): Row[] => rows.flatMap((r) => [r, ...all(r.children)]);
    const row = picking && shell && all(shell.spaces.flatMap((s) => [...s.favorites, ...s.pinned, ...s.today])).find((r) => r.id === picking!.id), split = row?.split;
    if (row?.look?.picks) return { icon: { emoji: "" }, kind: "tab", group: row.look.picks };
    if (row?.folder) return { icon: row.look?.icon?.startsWith("emoji:") ? { emoji: row.look.icon.slice(6) } : { emoji: "", symbol: row.look?.icon }, kind: "folder" };
    if (row && !split) return { icon: { emoji: "" }, kind: "tab" };
    return split ? { icon: { emoji: split.emoji ?? "", symbol: split.symbol }, kind: "split" } : undefined;
  });
  const width = $derived(shell?.sidebarWidth ?? 328);
  /** The sidebar is on the right [SidebarSide]: the window is the left one's mirror, but for its buttons. */
  const right = $derived(!!shell?.look?.right);
  /** The sidebar over the page, or on its way to the page's side: it is in front until it is there. */
  let out = $state(false);
  let going: "docks" | "tucks" | undefined;
  let moved = $state(0);
  const beside = $derived(!!shell?.sidebar || !!shell?.floating);
  // The Library [LibrarySwipe]: it slides in over the tabs, which stay put and recede; the sidebar goes to its width, and
  // the page follows its edge without being laid out again [LibraryWidth.page].
  let library = $state.raw<LibraryState>();
  let reveal = $state(0);
  let around = $state(1280);
  let tall = $state(800);
  const wanted = $derived(library ? libraryWidth(library.page, shell?.spaces.length ?? 1, around) : 0);
  let wide = $state(0);
  /** The tabs are under it, or beside the page. */
  const tabbed = $derived(shell?.library ? !shell.library.fromHidden : !!shell?.sidebar);
  const base = $derived(tabbed ? width : 0);
  /** contentInset and contentCornerRadius, or as far in and as round as Settings ▸ Page edges says. */
  const inset = $derived(shell?.look?.margin ?? 10), round = $derived(shell?.look?.corner ?? 6);
  /** Windows' buttons are there: not while the window has the screen. */
  const buttoned = $derived(!!shell?.caption && !shell.fullScreen);
  /** Windows' buttons are over the sidebar, or the Library, and the page has its whole height. */
  const capped = $derived(right && buttoned && (!!shell?.sidebar || !!shell?.library || reveal > 0));
  /** The bar in the window's top right corner: Windows' buttons are at its end. */
  const corner = $derived.by(() => {
    if (!shell || !buttoned || shell.little || capped) return undefined;
    const tops = shell.panes?.panes.filter((p) => p.frame.y < 1) ?? [];
    const last = tops.reduce<(typeof tops)[number] | undefined>((a, p) => (!a || p.frame.x > a.frame.x ? p : a), undefined);
    // Too narrow for its own buttons and these: they have their strip.
    return last?.bar && !last.floats && last.frame.width >= (tops.length > 1 ? 360 : 320) ? last : undefined;
  });
  /** The room a pane's bar takes above its page. */
  const barOf = (p: PaneState) => (p.floats ? 0 : barHeight(p.bar));
  /** How far the page goes past the window beside the Library: its bar's end stays in sight. */
  const past = $derived(reveal ? Math.round(Math.max(0, wide + pageWidth(around, wide, tabbed ? width : undefined, inset) - around + inset) * Math.min(1, reveal)) : 0);
  /** What is above the page: contentInset, or the strip with Windows' buttons. */
  const pageTop = $derived((buttoned && !corner && !capped) || (shell?.loosePins && !shell.little) ? 32 : inset);
  /** Where Windows' buttons end; without them, the window's top. */
  const buttonsEnd = $derived(corner ? inset + barHeight(corner.bar) : buttoned && !capped ? 32 : 0);
  let told = $state.raw<WindowTold>({ active: true, maximized: false, hovered: "", pressed: "" });
  /** What the sidebar's place takes of the window. */
  const column = $derived(reveal ? Math.round(reveal > 1 ? wide * reveal : base + (wide - base) * Math.max(0, reveal)) : width);
  let sliding = 0, widening = 0, passing = 0;
  /** While the sidebar comes or goes the page keeps the wider of its two sizes and moves past the window's edge: laid out
   *  again at each step it can't follow [SidebarSlidePages.frozen]. It is laid out once, as it leaves or once it is there. */
  let passes = $state(false);
  function pass() {
    cancelAnimationFrame(passing);
    passes = true;
    // One step more than the sidebar's, whose clock starts a frame later.
    run(sidebarMs + 34, (t) => t, () => moved++, (id) => (passing = id), () => { passes = false; moved++; });
  }
  function run(ms: number, ease: (t: number) => number, at: (t: number) => void, frame: (id: number) => void, done?: () => void) {
    const from = performance.now();
    const step = () => {
      const t = moves() ? Math.min(1, (performance.now() - from) / ms) : 1;
      at(ease(t));
      if (t < 1) frame(requestAnimationFrame(step)); else { frame(0); done?.(); }
    };
    step();
  }
  function follow(next: ShellState) {
    const was = library, opening = !shell?.library && !!next.library, closing = !!shell?.library && !next.library;
    if (next.library) library = next.library;
    if (next.library) {
      const to = libraryWidth(next.library.page, next.spaces.length, innerWidth), from = wide;
      if (!was || opening) wide = to;
      // showLibrary: another page of another width, over 0.1 s.
      else if (was.page !== next.library.page && to !== from) { cancelAnimationFrame(widening); run(100, sidebarEase, (t) => (wide = from + (to - from) * t), (id) => (widening = id)); }
    }
    if (!opening && !closing) return;
    asked = false;
    if (closing) { dropped = false; if (reveal && toward !== 0) slideTo(0); else if (!reveal) gone(); } else if (gripped !== undefined) reveal = gripped; else if (!dropped) slideTo(1);
  }
  // Two fingers on it [LibrarySwipe]: `gripped` is where they have it, and `toward` where it goes once let go. It opens as they
  // set off, so `asked` until the shell has, and `dropped` when they gave it up before.
  let gripped: number | undefined, toward: number | undefined, asked = false, dropped = false;
  let swiped = $state(false);
  const gone = () => { library = undefined; wide = 0; swiped = false; };
  function slideTo(to: 0 | 1, speed = 0) {
    cancelAnimationFrame(sliding);
    toward = to;
    const from = reveal - to;
    let start: number | undefined;
    const step = (now: number) => {
      start ??= now - 1000 / 60;
      const t = (now - start) / 1000, x = settling(from, speed, t);
      if (moves() && (Math.abs(x) * wide >= 0.25 || Math.abs(settlingSpeed(from, speed, t)) * wide >= 5)) { reveal = to + x; sliding = requestAnimationFrame(step); return; }
      reveal = to;
      toward = undefined;
      if (to) swiped = false; else gone();
    };
    if (moves()) sliding = requestAnimationFrame(step); else step(0);
  }
  const pager = new Pager({
    spaces: () => shell?.spaces ?? [], focused: () => shell?.spaces.findIndex((s) => s.id === shell?.focusedSpace) ?? 0, width: () => width,
    off: () => !shell || !!shell.swipeOff || !!shell.standalone || !!shell.little || busy || (!!shell.bar && !shell.home?.searching), offersNew: () => !shell?.incognito,
    focus: (id) => send({ do: "focusSpace", id }), newSpace: () => send({ do: "perform", title: "newSpace" }),
    library: {
      reveal: () => reveal, toward: () => toward, open: () => !!shell?.library, allowed: () => beside, width: () => wide || wanted || 1, fromHidden: () => !!shell?.library?.fromHidden,
      drag(r) {
        cancelAnimationFrame(sliding);
        toward = undefined;
        gripped = r;
        swiped = true;
        dropped = false;
        if (!shell?.library && !asked) { asked = true; send({ do: "library", title: "open" }); }
        if (library && shell?.library) reveal = gripped;
      },
      settle(to, speed) {
        gripped = undefined;
        if (!to && (shell?.library || asked)) { dropped = !shell?.library; send({ do: "library", title: "leave" }); }
        if (library && reveal !== to) slideTo(to, speed);
      },
      press: () => send({ do: "library", title: "open" }),
    },
  });
  /** What is under a wheel over the Library has no more to scroll that way: the cards go first, and the rail takes no swipe. */
  function spent(event: WheelEvent): boolean {
    if (shell?.library?.page !== "spaces") return true;
    const cards = (event.target as Element).closest(".strip"), end = !!cards && cards.scrollLeft >= cards.scrollWidth - cards.clientWidth - 1, right = (event.deltaX || event.deltaY) > 0;
    return event.deltaX && !event.shiftKey ? (cards ? end && right : false) : !cards || (right ? end : cards.scrollLeft <= 1);
  }
  const wheel = (event: WheelEvent) => { if ((event.target as Element).closest("[data-pages]") && pager.wheeled(event, spent(event))) event.preventDefault(); };
  /** A finger across the sidebar goes from space to space, as two do on a touch pad. */
  let touch: { id: number; x: number; y: number } | undefined;
  function finger(event: PointerEvent) {
    if (event.pointerType !== "touch") return;
    const on = event.target as Element;
    if (event.type === "pointerdown") {
      if (touch || !event.isPrimary || !on.closest("[data-pages]") || on.closest("input, [role=slider], .strip")) return;
      touch = { id: event.pointerId, x: event.clientX, y: event.clientY };
      pager.finger("down");
    } else if (touch && event.pointerId === touch.id) {
      if (event.type === "pointermove" && !drag.id && !lifted()) {
        const mine = pager.finger({ dx: event.clientX - touch.x, dy: event.clientY - touch.y }, event.timeStamp);
        [touch.x, touch.y] = [event.clientX, event.clientY];
        // Kept past the sidebar's edge.
        if (mine && !frame?.hasPointerCapture(event.pointerId)) frame?.setPointerCapture(event.pointerId);
      } else if (event.type !== "pointermove") { touch = undefined; pager.finger("up"); }
    }
  }
  $effect(() => { if (!widening && reveal && library) wide = wanted; });
  $effect(() => () => { cancelAnimationFrame(sliding); cancelAnimationFrame(widening); cancelAnimationFrame(passing); });
  /** How far in from the window's edges what hangs from the sidebar is. */
  const off = $derived(shell?.floating && !shell.sidebar ? shell.floating.margin : 0);
  let frame = $state<HTMLElement>();
  let page = $state<HTMLElement>();
  let peekOver = $state<{ wheeled(what: WheelTold): void }>(), littleOver = $state<{ wheeled(what: WheelTold): void }>();
  let hole = $state<DOMRect>();

  // The host is given once, at the start.
  // svelte-ignore state_referenced_locally
  const send = host.send;
  // svelte-ignore state_referenced_locally
  host.window?.((state) => { told = state; });
  // svelte-ignore state_referenced_locally
  host.wheel?.((what) => { pager.told(what); peekOver?.wheeled(what); littleOver?.wheeled(what); });
  $effect(() => () => pager.stop());
  // svelte-ignore state_referenced_locally
  host.listen((state) => {
    const at = (id?: string) => state.spaces.findIndex((s) => s.id === id);
    if (shell && shell.focusedSpace !== state.focusedSpace) {
      const was = shell.focusedSpace;
      pager.went({ id: was, index: at(was) }, state.focusedSpace, at(state.focusedSpace));
    }
    follow(state);
    // On its way back it stays in front of the page to its end (Sidebar's `gone`): the page would hide it at once.
    const goes = state.sidebar ? "docks" : "tucks";
    if (state.floating && !state.sidebar) { out = true; going = undefined; }
    else if (shell?.floating && !shell.sidebar && !state.library && moves()) going = goes;
    else if (going !== goes || state.library || !moves()) { out = false; going = undefined; }
    if (shell && !shell.sidebar !== !state.sidebar && !shell.floating && !state.floating && !shell.library && !state.library && !reveal && moves()) pass();
    shell = state;
    icons.turns = state.icons ?? {};
    pageOver.popups = state.page?.popups ?? [];
  });
  pageOver.send = send;
  icons.send = send;

  const space = $derived(shell?.spaces.find((s) => s.id === shell?.focusedSpace));
  const ground = $derived(JSON.stringify([space?.palette.ground, space?.palette.grain]));
  /** A space's ground fades in as it comes; one being edited follows the pad. */
  const groundMs = () => (moves() && !shell?.theme && !pager.moving ? spaceMs : 0);
  /** The ground of the space a swipe or a change of space is part of the way from, or to. */
  const passed = $derived(pager.ground && shell?.spaces.find((s) => s.id === pager.ground!.id)?.palette);
  /** Where the last press was: the theme editor opens there. */
  let click = $state<number>();
  /** Beside the card its brush is on, where there is room [editSpaceThemeBeside]. */
  let cardEdge = $state<number>();
  const find = (rows: Row[], id?: string): Row | undefined => {
    for (const r of rows) { const hit = r.id === id ? r : find(r.children, id); if (hit) return hit; }
    return undefined;
  };
  const anyRow = (id: string) => { for (const s of shell?.spaces ?? []) { const hit = find([...s.pinned, ...s.today], id); if (hit) return hit; } return undefined; };
  const row = $derived(space && find([...space.favorites, ...space.pinned, ...space.today], space.selectedTab));
  /** Add Split View's pane has no page yet. */
  const tab = $derived(row?.url ? row : undefined);
  const panes = $derived(shell?.panes);
  const easel = $derived(row?.easel && !panes ? shell?.easels?.find((e) => e.page === row.id) : undefined);
  const peekEasel = $derived(shell?.easels?.find((e) => e.page === shell?.peek?.id));
  const away = (id: string) => shell?.elsewhere.includes(id) ?? false;
  const colours = $derived(space && coloursOf(space));
  const busy = $derived(!!menu || !!shell?.page?.history || !!picking || !!media || !!shell?.makingSpace || !!shell?.settings || !!shell?.importing || !!shell?.update || !!shell?.dialog || !!shell?.essentials || !!shell?.shareCra || !!shell?.profileDialog || !!shell?.switcher || !!shell?.theme || !!shell?.siteControls || !!shell?.ring || !!shell?.little?.menu || !!shell?.little?.extensionsOpen || !!shell?.portrait);
  const over = $derived(!!shell?.bar || busy);
  /** The page has the whole screen: the interface comes over it for a toast, and shows nothing else. */
  const full = $derived(!!shell?.page?.full && !over);
  /** The pinned extensions, in a window with no page's bar for them. */
  const loose = $derived(shell && !shell.little && !full && !shell.importing ? (shell.loosePins ?? []) : []);
  /** What is over the page is a panel in its middle, away from the strip: that still moves the window. */
  const stripFree = $derived(!!shell?.caption && (!shell.bar || !!shell.home?.searching) && !menu && !picking && !media && !shell.theme && !shell.ring && !shell.switcher && !shell.little);
  /** The sidebar's own buttons stay at the window's top while it is hidden and no page's bar has them. */
  const hiddenTops = $derived(!!shell?.caption && !shell.sidebar && !corner && !full && !reveal && !shell.little && !shell.importing);
  /** Everything but the page's place: the page shows through when the interface is in front, and never blinks as it comes or goes. */
  const holes = $derived.by(() => {
    if (!row || !hole) return undefined;
    const { x: left, y: top } = hole, mid = { x: left + hole.width / 2, y: top + hole.height / 2 };
    // A page under its bar is square at the top.
    const pages = panes ? panes.panes.filter((p) => !p.empty && !p.easel && !away(p.id)).map((p) => ({ x: left + p.frame.x, y: top + p.frame.y + barOf(p), w: p.frame.width, h: p.frame.height - barOf(p), t: barOf(p) ? 0 : round }))
      : tab && !away(tab.id) ? [{ x: left, y: top, w: hole.width, h: hole.height, t: round }] : [];
    if (!pages.length) return undefined;
    return allBut(pages.map(({ x, y, w, h, t }) => cut({ x: mid.x + (x - mid.x) * back.x, y: mid.y + (y - mid.y) * back.y, w: w * back.x, h: h * back.y }, t, round)));
  });

  // A Peek over the page [PeekInWindow]: the page stands back and fades into the ground, and its card's page shows through a
  // hole of its own.
  const peek = $derived(shell?.peek);
  const peekArea = $derived({ x: beside && shell?.sidebar && !right ? column : 0, y: Math.max(0, buttonsEnd - inset), w: around - (beside && shell?.sidebar ? column : 0), h: tall - Math.max(0, buttonsEnd - inset) });
  const peekCard = $derived(cardIn(peekArea));
  let peekLanded = $state(false);
  /** How far back the page is: 0 its place, 1 behind the Peek. */
  let backness = $state(0);
  let pop = $state(1);
  const back = $derived.by(() => { const s = stands(backness, hole?.width ?? 0, hole?.height ?? 0); return { x: s.x * pop, y: s.y * pop }; });
  let stepping = 0, returning = false;
  function each(ms: number, at: (t: number) => void, done?: () => void) {
    cancelAnimationFrame(stepping);
    const from = performance.now(), step = () => { const t = performance.now() - from; if (t < ms) { at(t); stepping = requestAnimationFrame(step); } else { stepping = 0; done?.(); } };
    step();
  }
  function veil(on: boolean, moving: boolean) {
    cancelAnimationFrame(stepping);
    const from = backness, to = on ? 1 : 0;
    returning = !on && moving;
    pop = 1;
    if (!moving) { backness = to; return; }
    each(standingMs, (t) => (backness = from + (to - from) * standing(t, on)), () => { backness = to; returning = false; });
  }
  let peeked: string | undefined, popped: number | undefined;
  $effect.pre(() => {
    const id = peek?.id, pops = shell?.pops;
    untrack(() => {
      if (id !== peeked) { peeked = id; peekLanded = false; if (!returning) veil(false, false); }
      if (pops !== popped && popped !== undefined && moves()) each(peekLook.pop[1]!, (t) => (pop = popAt(t)), () => (pop = 1));
      popped = pops;
    });
  });
  $effect(() => () => cancelAnimationFrame(stepping));
  let toldScale = "1 1";
  $effect(() => { const s = `${back.x} ${back.y}`; if (s !== toldScale) { toldScale = s; send({ do: "pageScale", x: back.x, y: back.y }); } });
  /** Where a page is in the window, as it stands. */
  const spot = (id: string) => {
    if (id === peek?.id) return peekHole;
    const pane = panes?.panes.find((p) => p.id === id), bar = pane ? barOf(pane) : 0;
    if (!hole || (panes && !pane)) return undefined;
    return pane ? { x: hole.x + pane.frame.x, y: hole.y + pane.frame.y + bar, w: pane.frame.width, h: pane.frame.height - bar } : { x: hole.x, y: hole.y, w: hole.width, h: hole.height };
  };
  const peekBar = $derived(peek?.bar && !peek.floats), corners = $derived(peekBar ? 0 : peekLook.corner), under = $derived(peekBar ? peekLook.bar : 0);
  const peekHole = $derived(peek && peekLanded && !peek.easel ? { x: peekCard.x, y: peekCard.y + under, w: peekCard.w, h: peekCard.h - under } : undefined);
  const peekCut = $derived(peekHole && allBut([cut(peekHole, corners, peekLook.corner)]));
  /** The same hole in the page's card, which is drawn scaled about its middle. */
  const mainCut = $derived.by(() => {
    if (!peekHole || !hole) return undefined;
    const x = (v: number) => (v - hole!.x - hole!.width / 2) / back.x + hole!.width / 2, y = (v: number) => (v - hole!.y - hole!.height / 2) / back.y + hole!.height / 2;
    return allBut([cut({ x: x(peekHole.x), y: y(peekHole.y), w: peekHole.w / back.x, h: peekHole.h / back.y }, corners, peekLook.corner)]);
  });
  const veiled = $derived.by(() => {
    if (!hole) return undefined;
    const dx = (hole.width * (1 - back.x)) / 2, dy = (hole.height * (1 - back.y)) / 2;
    return `inset(${hole.y + dy}px ${around - hole.x - hole.width + dx}px ${tall - hole.y - hole.height + dy}px ${hole.x + dx}px round ${round}px)`;
  });
  /** The site controls of the focused pane's bar, which come before the sidebar's (siteControlsAnchor): x, y, width, height. */
  let barSites = $state.raw<number[]>();
  /** What the sidebar's address shows. */
  const addressed = $derived(tab && peek ? { ...tab, url: peek.url } : tab);

  $effect(() => {
    const dark = matchMedia("(prefers-color-scheme: dark)");
    const tell = () => send({ do: "systemDark", on: dark.matches });
    tell();
    dark.addEventListener("change", tell);
    return () => dark.removeEventListener("change", tell);
  });

  /** A mouse's back and forward buttons over the sidebar go to the page before and after [MouseButtonSpaceSwitch], as they are let go. */
  function side(event: MouseEvent) {
    if ((event.button !== 3 && event.button !== 4) || !(event.target as Element).closest("[data-pages]") || shell?.standalone) return;
    event.preventDefault();
    if (event.type === "mouseup") pager.step(event.button === 3 ? -1 : 1);
  }

  /** The last toast, for a screen reader; emptied first, so that the same words are said again. */
  let said = $state("");
  const news = $derived(shell?.toast ? `${shell.toast.n} ${shell.toast.text}` : "");
  $effect(() => {
    const text = news.slice(news.indexOf(" ") + 1);
    said = "";
    if (!text) return;
    const soon = setTimeout(() => (said = text), 50);
    return () => clearTimeout(soon);
  });
  /** [LaunchShimmer] The band that rises up the window as Cra starts, over the page too. */
  let rising = $state(false);
  $effect(() => { if (shell?.launches) { rising = moves(); send({ do: "launched" }); } });

  // The page is over the interface but while something of the interface's opens over it.
  // An easel in a Peek is the interface's own, over the page as well.
  const front = $derived(over || !!peek?.easel || rising);
  // Asked again as a panel opens while the band rises: the order is also what gives the interface the keys.
  $effect(() => { void over; if (front) { send({ do: "overlay", on: true }); return () => send({ do: "overlay", on: false }); } });

  // The engine lays the real page over this box, and drags the window by the title bar.
  let toldPlaces = "";
  /** Its place at rest: behind a Peek it is drawn smaller. */
  const unscaled = (node: HTMLElement) => {
    // As it is drawn, which the state may be ahead of.
    const r = node.getBoundingClientRect(), [x = 1, y = 1] = (node.style.transform.match(/[\d.]+/g) ?? []).map(Number), w = r.width / x, h = r.height / y, near = (v: number) => Math.round(v * 100) / 100;
    return x === 1 && y === 1 ? r : new DOMRect(near(r.x + (r.width - w) / 2), near(r.y + (r.height - h) / 2), near(w), near(h));
  };
  $effect(() => {
    const box = page, within = frame;
    if (!box || !within) return;
    void shell?.sidebar, void shell?.floating, void moved, void column, void library, void panes, void over, void stripFree, void corner, void loose, void busy, void shell?.home, void round, void shell?.floatBar?.out;
    const rects = (which: string) => [...within.querySelectorAll(which)].filter((e) => !e.closest("[inert]")).map((e) => { const r = e.getBoundingClientRect(); return [r.x, r.y, r.width, r.height]; });
    const tell = () => {
      const r = unscaled(box), inBar = rects("[data-bar-sites]")[0];
      const places: Command[] = [
        { do: "paneArea", x: r.width, y: r.height },
        { do: "pageBounds", x: r.x, y: r.y, width: r.width, height: r.height, corner: round },
        // The button an extension's popup hangs from, drawn or not: none where one could leave the window.
        { do: "sites", at: popupButton(shell?.little ? rects("[data-sites]")[0] : inBar ?? (beside && !reveal ? [right ? around - off - 40 : off + width - 40, off + 50 + (buttoned && right && !shell?.navigationInBar && width < 290 ? 32 : 0), 28, 28] : undefined)) },
        { do: "drag", at: rects(over && stripFree && (busy || !shell?.home?.searching) ? ".strip, main [data-drag]" : "[data-drag]"), but: rects("[data-control]"), over: stripFree },
        { do: "windowButtons", at: rects("[data-caption]") },
      ];
      // Every state from the shell comes through here, most with nothing moved.
      if (toldPlaces === (toldPlaces = JSON.stringify(places))) return;
      hole = r;
      barSites = inBar;
      places.forEach(send);
    };
    const watch = new ResizeObserver(tell);
    tell(); // a window that is covered draws nothing, and observes nothing
    watch.observe(box);
    return () => watch.disconnect();
  });

  // A share link in the making: each picture drawn at the size asked, one at a time.
  let shrinking: number | undefined;
  $effect(() => {
    const asked = shell?.easelShrink;
    if (!asked || asked.n === shrinking) return;
    shrinking = asked.n;
    void (async () => {
      for (const { file, path, side } of asked.pictures) {
        const image = new Image();
        image.src = small(path, side);
        const text = await image.decode().then(() => shrunk(image, side, side <= 64), () => undefined);
        send({ do: "easel", easel: { act: "shrunk", n: asked.n, at: [side], text: `${file}|${text ?? ""}` } });
      }
    })();
  });

  const covers = new Map<symbol, number[]>();
  /** Something over the page that leaves it its keys, and its clicks around it: a toast, a permission request. What moves
      it goes in `moves`. */
  const cover = (..._moves: unknown[]) => (node: HTMLElement) => {
    const mine = Symbol(), { x, y, width: w, height: h } = node.getBoundingClientRect();
    covers.set(mine, [x, y, w, h]);
    send({ do: "notice", at: [...covers.values()] });
    // The next one's place is told with this one's going.
    return () => { covers.delete(mine); queueMicrotask(() => send({ do: "notice", at: [...covers.values()] })); };
  };
  /** Settings ▸ Click beside the Library closes it: the press goes no further, nor a second one while it leaves. */
  const leaveBeside = (e: PointerEvent) => { if (e.button === 0 && shell?.library) send({ do: "library", title: "leave" }); };
  // A tab over the panes: a room opens where it would go.
  let last = "";
  function overPanes(event: DragEvent) {
    if (!drag.tab || !page) return;
    event.preventDefault();
    drag.over = drag.combine = undefined;
    const box = page.getBoundingClientRect(), x = Math.round(event.clientX - box.x), y = Math.round(event.clientY - box.y);
    if (last !== (last = `${x} ${y}`)) send({ do: "paneDrag", id: drag.tab.id, x, y });
  }
  function leavePanes(event: DragEvent) {
    if (!drag.tab || page?.contains(event.relatedTarget as Node)) return;
    last = "";
    send({ do: "paneDrag", id: drag.tab.id });
  }
  function dropOnPanes(event: DragEvent) {
    event.preventDefault();
    const id = drag.tab?.id;
    last = "";
    endDrag();
    if (id) send({ do: "paneDrop", id });
  }
  // Esc ends a drag with no drop.
  let dragged: string | undefined;
  $effect(() => { if (drag.tab) dragged = drag.tab.id; else if (dragged && last) { last = ""; send({ do: "paneDrag", id: dragged }); } });
  const windows = navigator.userAgent.includes("Windows");
  let altRight = false;
  function released(event: KeyboardEvent) {
    altRight = rightAlt(event, altRight);
    if (["Control", "Shift", "Alt"].includes(event.key)) send({ do: "key", code: event.keyCode, modifiers: held(event), up: true });
  }
  // The Boost picker's menu, where the page was clicked; closed with nothing chosen, the page picks on.
  const pick = $derived(JSON.stringify(shell?.boost?.pick));
  $effect(() => {
    const at = pick && (JSON.parse(pick) as BoostPick), box = untrack(() => hole);
    if (!at || !box) return;
    const items = pickMenu(at);
    menu = { items, x: box.x + at.x, y: box.y + at.y };
    return () => { if (menu?.items === items) menu = undefined; };
  });
  // Share…'s list hangs from the page's top centre, as the Mac's.
  $effect(() => {
    if (!shell?.shares) return;
    const box = untrack(() => hole), items = shareMenu();
    menu = { items, x: box ? box.x + box.width / 2 : around / 2, y: box?.y ?? 0 };
    return () => { if (menu?.items === items) menu = undefined; };
  });
  const closeMenu = (chosen = false) => { menu = undefined; if (!chosen && shell?.boost?.pick) send(boost("picked")); if (!chosen && shell?.shares) send({ do: "share", title: "close" }); };
  $effect(() => { if (menu || picking) { send({ do: "sidebarHold", on: true }); return () => send({ do: "sidebarHold", on: false }); } });
  function key(event: KeyboardEvent) {
    altRight = rightAlt(event, altRight);
    if (event.defaultPrevented) return;
    // [LibraryEscape]; with the page holding the keys, the page keeps it. The filter's Done has it first.
    if (event.key === "Escape" && !held(event) && !event.repeat && shell?.library && !over) {
      event.preventDefault();
      return send(shell.library.filter ? { do: "library", title: "filter", on: false } : { do: "library", title: "leave" });
    }
    if (event.key === "Escape" && !held(event) && peek && !over) { event.preventDefault(); return send({ do: "key", code: 27, modifiers: event.repeat ? 8 : 0 }); }
    if (event.key === "Escape" && !held(event) && shell?.page?.readers && !over) { event.preventDefault(); return send({ do: "key", code: 27, modifiers: 0 }); }
    if (event.key === "Escape" && !held(event) && shell?.picks && !over) { event.preventDefault(); return send({ do: "key", code: 27, modifiers: 0 }); }
    if (shell?.ring && !held(event) && !["Control", "Shift", "Alt", "Meta"].includes(event.key)) { event.preventDefault(); return send({ do: "ring", title: event.key }); }
    const press = shellKey(event, event.target instanceof HTMLInputElement || event.target instanceof HTMLTextAreaElement, altRight || !windows);
    if (!press) return;
    event.preventDefault();
    send({ do: "key", ...press });
  }
  function resize(event: PointerEvent) {
    const handle = event.currentTarget as HTMLElement;
    handle.setPointerCapture(event.pointerId);
    const from = event.clientX;
    let x = from, at = event.timeStamp;
    send({ do: "sidebarResize", title: "begin" });
    handle.onpointermove = (e) => {
      const speed = Math.abs(e.clientX - x) / Math.max(1, e.timeStamp - at) * 1000;
      [x, at] = [e.clientX, e.timeStamp];
      send({ do: "sidebarResize", title: "drag", x: x - from, y: speed });
    };
    handle.onpointerup = handle.onpointercancel = () => { handle.onpointermove = handle.onpointerup = handle.onpointercancel = null; send({ do: "sidebarResize", title: "end" }); };
  }
</script>

<!-- What comes under a drag that rests (a room opening) takes it at once: a drop before the next move was refused. -->
<!-- What a screen reader says as it comes: its place is there before the words are. -->
<div class="said" role="status">{said}</div>
<!-- The wheel's button on a list that scrolls starts Windows' scrolling by the pointer, which took the click that closes a tab. A field keeps it: Linux pastes with it. -->
<svelte:window onmousedown={(e) => { if (e.button === 1 && !(e.target as Element).closest?.("input, textarea")) e.preventDefault(); }} bind:innerWidth={around} bind:innerHeight={tall} ondragenter={(e) => { if (drag.id) e.preventDefault(); }} onpointerdowncapture={(e) => { if (shell?.ring) send({ do: "ringEnd" }); if (!shell?.theme) { click = e.clientY; const card = (e.target as Element).closest?.(".card")?.getBoundingClientRect(); cardEdge = card && (right ? Math.max(0, card.left - 382) : Math.min(card.right, around - 380)); } }} onkeydown={key} onkeyup={released} oncontextmenu={(e) => { if (!(e.target instanceof HTMLInputElement)) e.preventDefault(); }} />

{#snippet keeps(n?: number)}{#if n !== undefined}<button class="keeps" onclick={() => send({ do: "capture", title: "keep", n })}>{t("Save")}</button>{/if}{/snippet}
{#snippet captures()}
  {#if shell?.capture}{const at = $derived(spot(shell.capture.page))}{#if at}{#key shell.capture.n}<Capture capture={shell.capture} {at} {cover} {send} />{/key}{/if}{/if}
  {#if shell?.portrait}{const at = $derived(spot(shell.portrait.page))}{#if at}{#key shell.portrait.n}<Portrait portrait={shell.portrait} {at} width={around} height={tall} {send} />{/key}{/if}{/if}
{/snippet}
{#if shell?.little && space}
  <div class={["window", { caption: shell.caption, full }]} style={colours} style:color-scheme="light dark" bind:this={frame} {@attach fingers}>
    <Little bind:this={littleOver} little={shell.little} easel={shell.easels?.[0]} caption={!!shell.caption} back={shell.back} bar={!!shell.bar} float={shell.floatBar} bind:page {cover} {send} open={(items, x, y) => (menu = { items, x, y })} />
    {#if menu}<Menu {...menu} {send} pick={pickIcon} close={closeMenu} />{/if}
    <PageOver extras={shell.page} {spot} {cover} {send} />
    {@render captures()}
    {#if menu}<Menu {...menu} {send} pick={pickIcon} close={closeMenu} />{/if}
    {#if shell.bar}<CommandBar bar={shell.bar} dark={shell.little.card} little={shell.little.card ? "card" : "window"} {send} />{/if}
    {#if shell.dialog}{#key shell.dialog.title}<Dialog dialog={shell.dialog} {send} />{/key}{/if}
    {#if menu}<Menu {...menu} {send} pick={pickIcon} close={closeMenu} />{/if}
    {#if shell.permission}<div class="under">{#key shell.permission.n}<Permission permission={shell.permission} sidebar={false} width={0} {cover} {send} />{/key}</div>{/if}
    {#if shell.caption && !shell.little.card && (!shell.little.floats || shell.floatBar?.out)}<WindowButtons dark={!shell.little.tones.light} {told} {send} />{/if}
    {#if shell.toast}{#key shell.toast.n}<output class="little" aria-live="off" {@attach cover()} in:fade={{ duration: 120 }} out:fade={{ duration: 180 }}>{shell.toast.text}{@render keeps(shell.toast.saves)}</output>{/key}{/if}
  </div>
{:else if shell && space}
  <!-- What closes at the right closes its panels there too. -->
  <div class={["window", { full, rightClose: shell.caption, right }]} style={[colours, variables(shell.look)].filter(Boolean).join("; ")} style:--pageTop="{pageTop}px" style:--hangTop="{Math.max(inset, buttonsEnd) + 12}px" style:--off="{off}px" style:--sideRight={right && (shell.sidebar || reveal) ? `${column - inset}px` : undefined} style:color-scheme="light dark" bind:this={frame} {@attach fingers} onpointerdown={finger} onpointermove={finger} onpointerup={finger} onpointercancel={finger} onwheel={wheel} onmousedown={side} onmouseup={side} role="presentation">
    <div class="grounds" style:clip-path={peekCut}><div class="grounds" style:clip-path={holes}>
      {#key ground}<div class="ground" style:background={space.palette.ground} in:fade={{ duration: groundMs() }} out:fade={{ delay: groundMs(), duration: 0 }}>
        {#if space.palette.grain}<i style:background-image="url(./grain/{space.palette.grain.texture}.png)" style:opacity={space.palette.grain.opacity} style:mix-blend-mode={space.palette.grain.blend}></i>{/if}
      </div>{/key}
      {#if passed}<div class="ground" style:background={passed.ground} style:opacity={Math.min(1, Math.abs(pager.at) / pager.ground!.span)}>
        {#if passed.grain}<i style:background-image="url(./grain/{passed.grain.texture}.png)" style:opacity={passed.grain.opacity} style:mix-blend-mode={passed.grain.blend}></i>{/if}
      </div>{/if}
    </div></div>
    <div class={["side", { receding: reveal }]} style:width={reveal ? `${column}px` : undefined} style:--shrink={1 - 0.1 * Math.min(1, reveal)} style:--fade={swiped ? underAlpha(reveal) : Math.max(0, 1 - 2 * reveal)}
      style:--about={right ? `calc(100% - ${wide}px) 50%` : `${wide}px 50%`} inert={reveal > 0.5}>
    {#if shell.library ? tabbed : beside}
      <Sidebar {shell} appMenuHere={!corner} {space} tab={addressed} {width} {pager} {send} still={reveal > 0} open={(items, x, y, up) => (menu = { items, x, y, up })}
        settled={(docked) => { if (docked) { out = false; going = undefined; } moved++; }} gone={() => { if (!shell?.floating) { out = false; going = undefined; } }} />
    {/if}
    </div>
    {#if reveal && library}
      <Library {library} {shell} dark={space.palette.dark} lines={space.palette.railLines} inside={space.palette.railInside} width={wide} x={(reveal - 1) * wide} {right} capped={capped} {send} open={(items, x, y, up) => (menu = { items, x, y, up })} show={(path, from) => (media = { path, from })} />
      {#if !shell.caption}<div class="lights"><Lights {send} /></div>{/if}
    {/if}
    {#if !full && !reveal}<LoadingBar since={shell.loadingSince} tab={tab?.id} dark={space.palette.dark} left={shell.sidebar && !right ? column : inset} right={shell.sidebar && right ? column : inset} />{/if}
    {#if buttoned}<div class="strip" data-drag style:height="{pageTop}px" style:left="{(shell.sidebar || reveal) && !right && !shell.importing?.onboarding ? column : 0}px" style:right="{capped && !shell.importing?.onboarding ? column : 0}px"></div>{/if}
    {#if hiddenTops}<Navigation toggle back={shell.back} forward={shell.forward} {send} />{/if}
    {#if loose.length}<div class="loose" data-control style:right={capped ? `${column + 6}px` : buttoned ? "calc(6px + 3 * var(--captionWidth))" : "6px"}>
      {#each loose as pin, i (pin.id)}<button data-bar-sites={i === loose.length - 1 || undefined} aria-label={pin.name} title={pin.name} onclick={() => send({ do: "extensionAct", url: pin.id, title: "run" })}>
        {#if pin.icon}<img src="data:image/png;base64,{pin.icon}" alt="" width="28" height="28" />{:else}<span>{pin.name.slice(0, 1)}</span>{/if}</button>{/each}
    </div>{/if}
    {#if out}<div class="out" style:width="{width + 5}px" {@attach cover(width)}></div>{/if}
    {#if beside && !reveal}<div class={["handle", { floating: off }]} style:left={off && !right ? `${off + width - 6}px` : undefined} style:right={off && right ? `${off + width - 6}px` : undefined} role="separator" aria-orientation="vertical" onpointerdown={resize}
      ondblclick={() => send({ do: "sidebarResize", title: "reset" })}></div>{/if}
    <main style:background={shell.home?.look.card} style:flex={reveal || passes ? "none" : undefined} style:width={reveal ? `${pageWidth(around, wide, tabbed ? width : undefined, inset)}px` : passes ? `${pageWidth(around, 0, undefined, inset)}px` : undefined}
      style:transform={back.x === 1 && back.y === 1 ? undefined : `scale(${back.x}, ${back.y})`} style:clip-path={mainCut}
      style:margin-bottom={shell.boost?.shelf ? `calc(var(--contentInset) + ${boostLook.shelf}px)` : undefined}
      style:margin-left={reveal && !right ? `${tabbed ? 0 : Math.max(0, inset - column)}px` : undefined} style:margin-right={reveal && right ? `${tabbed ? 0 : Math.max(0, inset - column)}px` : undefined} class={{ alone: !shell.sidebar, blank: !row, fills: shell.look?.fills, bare: panes || !row || away(row.id) }} bind:this={page} role="presentation" ondragover={overPanes} ondragleave={leavePanes} ondrop={dropOnPanes}>
      {#if shell.home}<Home page={shell.home} bar={shell.home.searching ? shell.bar : undefined} covered={busy} {send} open={(items, x, y, up, end) => (menu = { items, x, y, up, end })} />{/if}
      {#if panes}<Panes {panes} corner={corner?.id} {past} drags={buttoned && !shell.peek} besideLibrary={library?.besideLeaves ? leaveBeside : undefined} settled={reveal === 1 ? wide : 0} window={shell.window} {away} slide={shell.slide} {cover} {send} open={(items, x, y, end) => (menu = { items, x, y, end })} {shell} />
      {:else if row && away(row.id)}{#key row.id}<Elsewhere window={shell.window} id={row.id} {send} />{/key}
      {:else if easel}{#key easel.board.id}<Easel {easel} {send} open={(items, x, y) => (menu = { items, x, y })} />{/key}
        {#if library?.besideLeaves}<div class="over" data-beside role="presentation" onpointerdown={leaveBeside}></div>{/if}
      {:else if drag.tab}<div class="over" {@attach cover()}></div>
      {:else if tab && !shell.home && library?.besideLeaves}<div class="over" data-beside {@attach cover(wide, reveal === 1, around)} role="presentation" onpointerdown={leaveBeside}></div>{/if}
      {#if shell.boost?.shelf}<ZapShelf shelf={shell.boost.shelf} zapped={shell.boost.editor.zapped} {send} />{/if}
    </main>
    {#if backness}
      <div class="veil" style:clip-path={peekCut}><div class="veil" style:clip-path={veiled}><div class="ground" style:background={space.palette.ground} style:opacity={Math.min(1, Math.max(0, (1 - peekLook.pageAlpha) * backness))}>
        {#if space.palette.grain}<i style:background-image="url(./grain/{space.palette.grain.texture}.png)" style:opacity={space.palette.grain.opacity} style:mix-blend-mode={space.palette.grain.blend}></i>{/if}
      </div></div></div>
    {/if}
    {#if peek}
      <div class="dismiss" style:left="{Math.max(peekLook.dismissInset, peekArea.x)}px" style:inset-block="{peekArea.y + peekLook.dismissInset}px {peekLook.dismissInset}px" style:right="{Math.max(peekLook.dismissInset, right && beside && shell.sidebar ? column : 0)}px" role="presentation" onclick={() => send({ do: "peek", id: peek.id, title: "background" })}></div>
      {#key peek.id}<Peek bind:this={peekOver} {peek} easel={peekEasel} area={peekArea} card={peekCard} lands={(there) => (peekLanded = there)} {veil} float={shell.floatBar} {cover} {send} open={(items, x, y) => (menu = { items, x, y })} />{/key}
    {/if}
    {#if shell.boost}{#key shell.boost.editor.id}<BoostEditor above={shell.caption ? buttonsEnd + 6 : 0} editor={shell.boost.editor} width={around} height={tall} {cover} {send} open={(items, x, y) => (menu = { items, x, y })} />{/key}{/if}
    <PageOver extras={shell.page} {spot} {cover} {send} />
    {@render captures()}
    {#if shell.bar && !shell.home?.searching}<CommandBar bar={shell.bar} dark={shell.incognito} {send} />{/if}
    {#if shell.makingSpace}<NewSpace {send} />{/if}
    {#if shell.settings}<Settings settings={shell.settings} spaces={shell.spaces} {send} />{/if}
    {#if shell.importing}<Import state={shell.importing} {send} />{/if}
    {#if shell.theme}<ThemeEditor above={shell.caption ? buttonsEnd + 6 : 0} theme={shell.theme} palette={space.palette} left={cardEdge ?? (right ? around - (beside ? column + off : 0) - 382 : beside ? column + off : 0)} {click} {send} />{/if}
    {#if shell.switcher}<Switcher switcher={shell.switcher} {send} />{/if}
    {#if shell.permission}{#key shell.permission.n}<Permission permission={shell.permission} sidebar={shell.sidebar && !shell.addressInBar} width={right ? around : column} at={barSites} {cover} {send} />{/key}{/if}
    {#if shell.notifyMe}<NotifyMe ask={shell.notifyMe} sidebar={beside && !shell.addressInBar} width={right ? around - off : column + off} at={barSites} {send} />{/if}
    {#if shell.developerExtensions}<DeveloperExtensions list={shell.developerExtensions} {send} open={(items, x, y) => (menu = { items, x, y })} />{/if}
    {#if shell.siteControls}<SiteControls controls={shell.siteControls} sidebar={beside && !shell.addressInBar} width={right ? around - off : column + off} at={barSites} {send} open={(items, x, y) => (menu = { items, x, y })} />{/if}
    {#if media}<MediaPreview library={shell.library} {...media} width={around} height={tall} still={!!menu} {send} open={(items, x, y) => (menu = { items, x, y })} close={() => (media = undefined)} />{/if}
    {#if menu}<Menu {...menu} {send} pick={pickIcon} close={closeMenu} />{/if}
    {#if picking && picked}<IconPicker {...picking} {...picked} {send} close={() => (picking = undefined)} />{/if}
    {#if shell.update}<Update update={shell.update} {send} />{/if}
    {#if shell.shareCra}<ShareCra share={shell.shareCra} {send} />{/if}
    {#if shell.essentials}<Essentials rows={shell.essentials} {send} />{/if}
    {#if shell.profileDialog}<ProfileDialog asked={shell.profileDialog} spaces={shell.spaces} profiles={shell.profiles ?? []} {send} />{/if}
    {#if shell.dialog}{#key shell.dialog.title}<Dialog dialog={shell.dialog} {send} />{/key}{/if}
    {#if shell.downloads.flight && beside && !reveal}{#key shell.downloads.flight.n}<DownloadFlight flight={shell.downloads.flight} {cover} />{/key}{/if}
    <Tips off={over || !!drag.id} cards={!!shell.tabCards} edge={reveal ? column : beside ? width + off : 0} {right} width={around} height={tall} {cover} />
    <!-- Its row's menu, and its own, are not in its way. -->
    <FolderPreview preview={shell.folderPreview} enabled={!!shell.folderPreviews} off={!!drag.id || !!reveal || (over && !menu)} rows={anyRow} x={right ? around - off - width : off + width} {right} height={tall} {cover} {send} open={(items, x, y) => (menu = { items, x, y })} />
    <SitePreview preview={shell.sitePreview} meeting={beside && !reveal ? shell.meeting : undefined} moved={shell} off={!!drag.id || !!reveal || !!shell.renaming || (over && !menu)} x={right ? around - off - width : off + width} {right} height={tall} {cover} {send} open={(items, x, y) => (menu = { items, x, y })} />
    {#if shell.tabCards && beside && !reveal}<TabCard off={over || !!drag.id} rows={anyRow} picks={shell.picks?.ids ?? []} renaming={shell.renaming} open={space.selectedTab} splits={!!row} blank={!!shell.standalone} x={right ? around - off - width : off + width} {right} height={tall} {cover} {send} />{/if}
    {#if shell.toast}{#key shell.toast.n}<output aria-live="off" {@attach cover()} in:fade={{ duration: 120 }} out:fade={{ duration: 180 }}>{#if shell.toast.tab}<button onclick={() => send({ do: "library", title: "view", id: shell!.toast!.tab })}>{shell.toast.text}</button>{:else if shell.toast.updates}<button onclick={() => send({ do: "update", title: "banner" })}>{shell.toast.text}</button>{:else}{shell.toast.text}{@render keeps(shell.toast.saves)}{/if}</output>{/key}{/if}
    {#if rising}<div class="shimmer" onanimationend={() => (rising = false)}></div>{/if}
    {#if buttoned}<WindowButtons dark={space.palette.dark} bar={right && beside ? undefined : corner?.bar} {told} {send} />{/if}
  </div>
{/if}

<style>
  .window { position: relative; isolation: isolate; display: flex; height: 100vh; overflow: hidden; color: var(--ink); }
  .window.right { flex-direction: row-reverse; }
  .side { display: flex; flex: none; }
  .receding > :global(aside) { scale: var(--shrink); opacity: var(--fade); transform-origin: var(--about); }
  .receding :global(.lights) { visibility: hidden; }
  .lights { position: absolute; z-index: 2; left: 0; top: 0; height: 44px; padding-top: 4px; display: flex; align-items: center; }
  .grounds, .ground { position: absolute; inset: 0; }
  .ground { isolation: isolate; }
  .ground i { position: absolute; inset: 0; background-size: 96px; }
  .grounds { z-index: -1; }
  .grounds .grounds { z-index: auto; }
  .veil { position: absolute; inset: 0; pointer-events: none; }
  .dismiss { position: absolute; }
  .handle { width: 8px; margin: 0 -4px; z-index: 1; flex: none; cursor: col-resize; touch-action: none; }
  /* [FloatingSidebarController] 6 px inside the edge: the page has the rest. */
  .handle.floating { position: absolute; z-index: 3; top: 5px; bottom: 5px; width: 6px; margin: 0; }
  .out { position: absolute; left: 0; top: 0; bottom: 0; pointer-events: none; }
  .right .out { left: auto; right: 0; }
  /* The card is the page alone (Settings ▸ toolbar off, Arc's default), contentInset from the window's edges. */
  .loose { position: absolute; z-index: 1; top: 3px; display: flex; gap: 4px; }
  .loose button { display: grid; place-items: center; width: 32px; height: 26px; border-radius: 7px; color: var(--secondary); transition: background 0.15s; }
  .loose button:hover { background: var(--hover); }
  .loose img { margin: -1px 0; }
  main { position: relative; flex: 1; min-width: 0; margin: var(--pageTop) var(--contentInset) var(--contentInset) 0; border-radius: var(--contentCornerRadius); box-shadow: 0 2px 6px rgb(0 0 0 / 0.25); }
  main.alone { margin-left: var(--contentInset); }
  .right main { margin-inline: var(--contentInset) 0; }
  .right main.alone { margin-right: var(--contentInset); }
  main.bare, main.fills { box-shadow: none; }
  main.blank { background: var(--emptyCard); }
  .over { position: absolute; inset: 0; }
  /* [LaunchShimmer]: as tall as the window, 42 % white in its middle, 0.4 s easing out. */
  .shimmer { position: absolute; z-index: 20; inset: 0; pointer-events: none; background: linear-gradient(rgb(255 255 255 / 0), rgb(255 255 255 / 0.42), rgb(255 255 255 / 0)); animation: rise 0.4s cubic-bezier(0.333, 0.667, 0.667, 1) both; }
  @keyframes rise { from { transform: translateY(100%); } to { transform: translateY(-100%); } }
  .said { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
  .strip { position: absolute; top: 0; right: 0; }
  .under { position: absolute; inset: 46px 0 0; --contentInset: 0px; --pageTop: 0px; --hangTop: 12px; pointer-events: none; }
  .under > :global(*) { pointer-events: auto; }
  /* [LittlePalette.toast] */
  .window.full { background: none; }
  .window.full > :global(:not(output)) { opacity: 0; }
  output.little { right: 8px; top: 8px; background: linear-gradient(rgb(41 18 77), rgb(33 16 61)); box-shadow: inset 0 0 0 1px rgb(33 14 66), 0 6px 22px rgb(0 0 0 / 0.3); }
  /* ShinyToast's button: a wash of its text. */
  .keeps { height: 26px; margin: -5px -4px -5px 10px; padding: 0 10px; border-radius: 8px; font-size: 13px; font-weight: 600; background: rgb(255 255 255 / 0.15); }
  .keeps:hover { background: rgb(255 255 255 / 0.25); }
  .caption output.little { right: calc(8px + 3 * var(--captionWidth)); }
  output { position: absolute; z-index: 6; right: calc(22px + var(--sideRight, 0px)); top: var(--hangTop); padding: 9px 14px; border-radius: 10px; font-size: 13px; font-weight: 500; color: #fff; background: rgb(26 26 26 / 0.92); box-shadow: 0 6px 22px rgb(0 0 0 / 0.3); }
</style>
