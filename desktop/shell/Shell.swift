import AppKit
import CraCore
import Foundation
import Observation

public typealias ShellListener = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void

/// What the interface asks for, one JSON object each.
struct ShellCommand: Decodable {
    enum Verb: String, Decodable {
        case openTab, selectTab, closeTab, pinTab, unpinTab, reopenTab
        case createSpace, focusSpace, cancelSpace
        /// A space's or a split's icon (Shell+Icon.swift).
        case setIcon, tintIcon
        /// A closed folder's tabs beside it (Shell+Previews.swift).
        case folderPreview
        /// The card beside a favorite or a pinned tab, and a meeting's (Shell+SitePreviews.swift); from the engine: its hidden pages.
        case sitePreview, meeting, hiddenPage
        case quit
        /// The interface wants the translations (l10n.ts).
        case texts
        /// Space `id` searches with the engine whose keyword is `title`; none: the usual one (Shell+SpaceMenu.swift).
        case spaceEngine
        /// Profiles (Shell+Profiles.swift): space `id` takes `title`, a new one named `title` for the spaces `ids`, its dialog.
        case setProfile, newProfile, profileDialog
        /// `title` done to the profile `id` (none: Default) in Settings; from the engine: a profile loaded, and what Chromium keeps for it.
        case profile, profileSettings
        /// A command of KeyBindingRegistry's, by `title`.
        case perform
        case favoriteTab, toggleFolder, moveItem
        /// Row or space `id` takes the name `title`; none keeps its own. `on`: the page has the keys again. And its field, which needs them.
        case renameItem, takeKeys
        /// The tab switcher (Shell+Switcher.swift): the pointer on card `n`, a click there, and away from it.
        case switcherHover, switcherPick, switcherCancel
        /// Settings (Shell+Settings.swift).
        case openSettings, closeSettings, setSetting, settingsSearch, folderPicked, setShortcut, setShortcutPriority, resetShortcut, resetShortcuts
        /// A row's menu, by `title` (Shell+Menu.swift).
        case act
        /// The command bar (Shell+Bar.swift).
        case barQuery, barMove, barHover, barScrolled, barPick, barReturn, barTab, barLeaveScope, barEscape, barDelete, barClose
        /// Edit Theme Color… (Shell+Theme.swift): `theme` does `title` to the open editor.
        case openTheme, closeTheme, theme
        /// From the engine: what it found for searchHistory (Shell+History.swift).
        case historyFound
        /// From the page: its address or title changed.
        case pageChanged
        /// From the page: it plays sound, or stopped.
        case pageAudible
        /// From the system: light or dark.
        case systemDark
        /// A page's permission request (Shell+Permissions.swift): from the engine, then from the interface.
        case permissionAsked, permissionWithdrawn, permission
        /// Downloads (Shell+Downloads.swift): the engine's report on `n`, the list opened or closed, and `title` done to row `url`.
        case download, downloadRemoved, downloadsOpen, downloadAct
        /// And: one started from this window's page, with the pointer at (`x`, `y`); `title` pressed on a renamed file's card `n`.
        case downloadStarted, downloadRenamed
        /// The Site Control Center (Shell+SiteControls.swift): the engine's extensions, then the interface's.
        case extensions, siteControls, extensionAct, siteAct
        /// Split View (Shell+Split.swift): the room there is, a page's own state from the engine, then what the interface does.
        case paneArea, pageNav, divider, paneAct, paneDrag, paneDrop, paneMove, combine, openLinkInSplit
        /// From the engine: the window came to the front, went behind another, or stands at (`x`, `y`), `width` × `height`, on `screen`.
        case activateWindow, deactivateWindow, windowFrame
        /// The sidebar's edge and the hidden sidebar over the page (Shell+Floating.swift): the pointer, from the engine; then the interface's.
        case pointer, pointerAway, sidebarHold, sidebarResize
        /// Shell+Toolbar.swift: the page whose bar hides until it is needed is at (`x`, `y`), and its bar is `n` high.
        case barArea
        /// From the engine: Chrome's search engines (Shell+SearchEngines.swift), then what Settings does with Cra's own.
        case searchEngines, engine
        /// Updates (Updates.swift): `title`, a DesktopUpdate.Action.
        case update
        /// The Library (Shell+Library.swift): `title` done to it, or to its row `id`.
        case library
        /// Peek (Shell+Peek.swift). From the engine: a page's link opens (`title`: "link", "newTab" or "window"), where the
        /// tab of the Peek `id` is, the link it has there, where that is as it closes, and whether its page uses the camera
        /// or microphone. Then `title` done to it.
        case linkOpens, peekFrom, peekFound, peekGoes, pageCapturing, peek
        /// A Little Window (Shell+Little.swift): `title` done to it.
        case little
        /// From the engine: another program opened `url` with Cra.
        case outsideLink
        /// A key (`title`) while the ring is on a row (Shell+KeyRing.swift), or a click, which ends it.
        case ring, ringEnd
        /// From the engine: its window has nothing to show.
        case openBar
        /// Ad blocking (Shell+Blocking.swift). From the engine: whether it took the network rules `id`, a page's new document, its
        /// end, and whether the page at `path` may not open `url`. Then `title` done to the block lists.
        case rulesTaken, videosReady, pageCommitted, pageGone, popupOpens, blockLists
        /// The import window (Shell+Import.swift): `title` done in it. From the engine: how many rows of a history it took, whether
        /// it has the passwords and cookies.
        case importing, historyTaken, credentialsTaken
        /// From the engine: whether Cra opens the links of other programs.
        case defaultBrowser
        /// From the engine as it starts: its version in `title`.
        case engineVersion
        /// Shell+Commands.swift. From the engine: the window is there, `on` when one can stay over others, and the clipboard's `text`, `on` with the
        /// keys in a field. Then Essential Keyboard Shortcuts' window, closed or with `title` "all".
        case windowMade, clipboard, essentials, address
        /// Shell+Routes.swift.
        case routes, quickActions
        /// Shell+AppIcon.swift.
        case appIcon
        /// Shell+Member.swift.
        case memberCard, shareCra
        /// The launch's shimmer has begun: once a window.
        case launched
        /// A sheet (Shell+Dialog.swift): its button `n` pressed, `title` in its field. From the engine: an extension install
        /// asked about, and no more.
        case dialog, installAsked, installWithdrawn
        /// Easels (Shell+Easels.swift): what the pointer or a key did on the one of the page `id`. From the engine: a live page's `title`.
        case easel, easelLive
        /// The home page (Shell+Home.swift): `title` done on it. From the engine: the file at `path` chosen for its Open File….
        case home, filePicked
        /// From the engine (Shell+PictureInPicture.swift): what a page said of its video (`title`), and whether it is in the window.
        case pictureFound, pictureInPicture
        /// From the engine: what the script `title` gave on the page `id`, its `text` (Shell+Boosts.swift).
        case evaluated
        /// Boosts (Shell+Boosts.swift): `title` done to the boost `id`, or to the open editor.
        case boost
        /// Live folders (Shell+LiveFolders.swift): `title` done to the folder `id`. From the engine: it makes the plugins' requests
        /// (`on`), and the answer to one: `n` its status, `url` where it ended, `title` the text.
        case liveFolder, fetches, fetched
        /// Pages (Shell+Page.swift). From the engine: whether the page lets go, the last window closing while files download, the
        /// pop-ups held back, the link under the pointer, a search's matches, a new zoom, the history asked for, another program
        /// asked for. Then `title` done over the page.
        case pageAnswered, lastCloses, pagePopups, linkHover, findFound, pageZoomed, pageHistory, appAsked, page
        /// From the page's menu: Open Link in Little Window.
        case openLinkInLittle
        /// From the engine (Shell+Asks.swift): a page's own dialog and "Save password?", asked and taken back; the secure DNS it has.
        case pageEnded, swipesBack, pageAsked, pageAskGone, passwordAsked, passwordAskGone, secureDNS
        /// And what a page took, Esc over its full screen, and the sites that open links (Shell+LinkHandlers.swift).
        case pageTook, fullscreenEscape, linkHandlers
        /// Shell+Extensions.swift.
        case extensionList
        /// Shell+Containers.swift.
        case containers
        /// Shell+Reader.swift, and Shell+WebApps.swift.
        case reader, apps, appLink
        /// Shell+Watch.swift.
        case notifyMe, mayRead, notified
        /// The sites' icons (Shell+SiteIcons.swift). From the engine: a page's own, those Chromium was given, and what a site it was
        /// asked about has. Then the row `id`, or a suggestion, at `url` has none.
        case pageIcon, iconsTaken, iconPage, iconFetched, iconWanted
        /// Rows picked with Ctrl and Shift (Shell+Picks.swift): `title` done to the picks from the row `id`.
        case picks
        /// Shell+Rows.swift: a link, text or file let go in the list `id`; the row `id` on the space `url`'s icon.
        case dropLink, dropOnSpace, tearOff
        /// The sidebar's player (Shell+Player.swift): `title` pressed on the card of the tab `id`. From the engine: a page's media
        /// session, what it takes, and its video sent back from the window to play on in its tab.
        case player, pageMedia, pageControls, pictureMinimized
        /// Shell+Capture.swift: `title` done in the capture mode or the portrait's popover `n`. From the engine: the picture `n` of a
        /// page, `x` by `y`; one the interface drew; whether one is on the clipboard or in a file; Capture Image… at a place. Share…'s list.
        case capture, portrait, captured, captureDrawn, captureKept, captureImage, share
        /// From the engine (Shell+Sleep.swift): how short of memory the computer is, and the sites Chrome keeps active.
        case memory, keepsActive
        /// Settings ▸ System ▸ Environment ▸ Sites…: `title` done to the site `id`.
        case keepActive
    }
    var `do`: Verb
    var id: UUID?
    var ids: [UUID]?
    /// A Chromium profile's folder; none: Default's.
    var profile: String?
    var languages: String?
    var url: String?
    var title: String?
    var text: String?
    var emoji: String?
    var on: Bool?
    var n: Int?
    var x: Double?
    var y: Double?
    var rows: [Shell.FoundPage]?
    var path: String?
    /// Pictures in base64: Cra's icon at each size.
    var paths: [String]?
    var state: String?
    var extensions: [DesktopExtensions.Report]?
    var back: Bool?
    var forward: Bool?
    var colour: String?
    var width: Double?
    var height: Double?
    var screen: [Double]?
    var engines: [SearchEngines.Report]?
    var name: String?
    var keyword: String?
    var install: DesktopInstallAsk?
    var easel: DesktopEaselEditor.Event?
}

/// What the interface draws. Whole each time: a sidebar is a few kilobytes.
struct ShellState: Encodable {
    struct Row: Encodable {
        var id: UUID
        var title: String
        var url: String?
        var folder: Bool
        var children: [Row]
        var expanded = false
        var unread = false
        /// A favorite's dot: its colour in light and in dark [FavoriteBadge]; and whether its site has one.
        var badge: [String]?
        var badges: Bool?
        /// Its site has a card on hover; a Calendar favorite's time to the next meeting, and its menu.
        var previews: Bool?
        var countdown: String?
        var calendar: Calendar?
        struct Calendar: Encodable {
            /// Live Calendar is on: the rest says how.
            var on: Bool
            var status: String
            var hover: Bool
            var countdown: Bool
            var link: [Link]
            struct Link: Encodable {
                var id: String
                var title: String
                var on: Bool?
            }
        }
        var audible = false
        var muted = false
        /// Its page uses the camera or microphone (RecordingDot).
        var recording: Bool?
        /// The Chromium folder its page loads in; none: Default's.
        var profile: String?
        /// The container its page is in.
        var container: DesktopContainers.Entry?
        /// A pinned tab away from its pinned page; not a live folder's, whose page is its item's.
        var away = false
        /// Its own name, not its page's.
        var renamed: Bool?
        /// A live folder; or on a tab of one, its plugin, whose icon it shows, and the line under its title.
        var live: Live?
        var liveIcon: String?
        var subtitle: String?
        /// Its page is an easel, which the interface draws: no address for the engine to open.
        var easel: Bool?
        /// A New Tab: the Cra mark goes where a page's icon does.
        var mark: Bool?
        /// Its own icon, a PNG in base64; `inked`: a symbol, black, which a dark space turns light (TabCustomIcon.followsTheme).
        var icon: String?
        var inked: Bool?
        /// A split, its panes the children.
        var split: Split?
        struct Split: Encodable {
            var vertical: Bool
            /// It has a name or an icon of its own, and shows it in place of its panes.
            var named: Bool
            /// Its own name.
            var name: String?
            var emoji: String?
            var symbol: String?
            /// Takes no more panes.
            var full: Bool
            /// The pane it opens on: the one that had the focus last.
            var last: UUID?
        }
        /// Its own colour, or its group's; what its menu can't do; a Tidy Tabs group or a group of links; a page is loaded for it.
        var tint: TintState?
        var off: [String]?
        var kind: String?
        var awake: Bool?
        /// A favorite's own colour (Tile Color).
        var tile: String?
        /// Not loaded, and Settings ▸ Fade tabs that aren’t loaded says so.
        var faded: Bool?
        /// Tabs inside a closed folder.
        var count: Int?
        var look: Folder?
        /// A folder's glyph (FolderIconLook, FolderIconStyle).
        struct Folder: Encodable {
            /// FolderIconPick.pickerID.
            var icon: String?
            /// The icon alone, no folder drawn.
            var alone: Bool?
            var style: FolderIconStyle?
            /// On cards, a group's own icon in the folder's place [GroupIcon]: its first tab's, or the one picked.
            var logo: Logo?
            /// Change Icon… is a tab's there: "logo", "folder", or "picked".
            var picks: String?
        }
        struct Logo: Encodable {
            /// The tab whose icon it is; nil for an empty group's slot, and for a picked one.
            var id: UUID?
            var url: String?
            var icon: String?
            var inked: Bool?
            var profile: String?
            var empty: Bool?
        }
        /// The tabs a closed folder keeps in sight (FolderPeek), and the list and place each is really in.
        var peeked: [Peeked]?
        struct Peeked: Encodable {
            var row: Row
            var list: UUID
            var index: Int
        }
    }
    struct Profile: Encodable { var id: UUID?; var name: String }
    struct Toast: Encodable, Equatable {
        var n: Int
        var text: String
        /// A click shows this tab.
        var tab: UUID?
        /// A click does what the update's card does.
        var updates: Bool?
        /// Its Save button puts this picture in a file.
        var saves: Int?
    }
    struct SpaceRow: Encodable {
        var id: UUID
        var title: String
        var emoji: String
        /// An SF Symbol's name.
        var symbol: String?
        /// A PNG, in base64; `tinted`: drawn in the theme's ink.
        var image: String?
        var tinted: Bool?
        /// Its profile's id; none: Default.
        var profile: UUID?
        var palette: DesktopPalette
        var selectedTab: UUID?
        /// Where moveItem puts a row: the lists' own ids.
        var favoritesList: UUID
        var pinnedList: UUID
        var todayList: UUID
        var favorites: [Row]
        var pinned: [Row]
        var today: [Row]
        /// Live Folders ▸ in its menu.
        var liveFolders: [DesktopLiveFolder.Item]?
        /// Shell+SpaceMenu.swift.
        var menu: SpaceMenuState?
        var containers: DesktopContainers.Menu?
        var headerHidden: Bool?
        var places: [SpaceMenuState.Place] = []
    }
    var window: UUID
    var incognito: Bool
    /// Its only space is its own: an incognito or Blank Window.
    var standalone: Bool
    /// Tabs on screen here whose page another window has.
    var elsewhere: [UUID]
    var focusedSpace: UUID
    var spaces: [SpaceRow]
    /// SVG, by live folder plugin.
    var pluginIcons: [String: String]?
    var sidebar: Bool
    var sidebarWidth: Double
    /// The hidden sidebar, out over the page.
    var floating: Shell.FloatingState?
    /// The engine follows the pointer.
    var tracks: Bool
    /// The bar that floats over the page, out or not (Shell+Toolbar.swift).
    var floatBar: Shell.FloatBar?
    /// The row the keyboard is on: its id, or "newTab".
    var ring: String?
    var folderPreview: DesktopFolderPreview?
    var folderPreviews: Bool?
    var sitePreview: DesktopSitePreview?
    var meeting: DesktopMeetingCard?
    /// The switcher's, on a tab it brought from another space: it takes no keys.
    var switcherRing: UUID?
    /// Goes up as the open tab's row is to be brought into sight.
    var reveals: Int
    var bar: BarState?
    var toast: Toast?
    /// The row whose name is being typed.
    var renaming: UUID?
    var makingSpace: Bool
    var switcher: SwitcherState?
    var settings: SettingsState?
    var theme: DesktopThemeEditorLook?
    /// View ▸ Appearance's Light or Dark, for the pages too; nil on Automatic.
    var forcedDark: Bool?
    var permission: PermissionState?
    var downloads: DownloadsState
    var siteControls: SiteControlsState?
    var developerExtensions: DeveloperExtensionsState?
    var notifyMe: NotifyMeState?
    /// The tabs' menus have Notify Me When This Page Changes….
    var watches: Bool?
    var panes: PanesState?
    /// With no tab there is no page's bar: the pinned extensions, for the window's top.
    var loosePins: [DesktopExtensions.Tile]?
    var library: LibraryState?
    /// The Peek on screen, and every one the window keeps the page of.
    var peek: PeekState?
    var peeks: [PeekPage]
    /// This is a Little Window, and has no sidebar.
    var little: LittleState?
    var importing: ImportState?
    var dialog: DesktopDialog.Look?
    var profiles: [Profile] = []
    var profileDialog: ProfileDialogState?
    /// Goes up with each Expand: the page's card swells and settles.
    var pops: Int
    var home: HomeState?
    var easels: [EaselState]?
    /// Pictures to draw smaller, for a link.
    var easelShrink: EaselShrink?
    var slide: PaneSlide?
    var boost: BoostState?
    /// The page has a boost of the user's on.
    var boosted: Bool?
    /// Over the pages: the link, find in page, pop-ups held back, Back's menu.
    var page: PageExtras?
    /// The shown page's.
    var back: Bool
    var forward: Bool
    var loading: Bool
    /// Hide Space Header, with one space: its icon goes too.
    var hidesDock: Bool?
    /// Folders are cards, and called groups.
    var cards: Bool?
    /// Where a Blank Window's tabs can move.
    var moveTo: [SpaceMenuState.Target]?
    /// The + New Tab row is under the tabs.
    var newTabBelow: Bool?
    /// Settings ▸ Design, where it isn't Arc's.
    var look: DesktopAppearance?
    /// Settings ▸ Favorites per row, past Arc's four, and Stretch the last row of favorites.
    var favoritesPerRow: Int?
    var stretchesFavorites: Bool?
    var swipeOff: Bool?
    /// Settings ▸ Tab card on hover.
    var tabCards: Bool?
    /// The keys help shows, by command, as menus write them.
    var tipKeys: [String: String]?
    /// The language Cra is in, none for English; and once, when the interface asks (`texts`), its translations.
    var language: String? = L10n.language == "en" ? nil : L10n.language
    var texts: [String: String]?
    var picks: PicksState?
    var groups: GroupsState?
    var player: PlayerState?
    /// The window's buttons are Windows' (DesktopWindowButtons), not the Mac's circles.
    var caption: Bool? = Self.windowButtons == .windows ? true : nil
    /// The window has the screen, and none of its buttons.
    var fullScreen: Bool?
    /// The bar above the page has the address, or ← → ↻: the sidebar doesn't (DesktopSidebarTop).
    var addressInBar: Bool?
    var navigationInBar: Bool?
    /// The ⌄ after the sidebar's ↻: a Developer Mode site's.
    var refreshMenu: Bool?
    /// Shell+AppMenu.swift.
    var appMenu: [[AppMenuRow]]?
    var reloadMenu: [[AppMenuRow]]?
    var editAddress: String?
    /// The updater's window, and its card in the sidebar (Updates.swift).
    var update: DesktopUpdate.Window?
    var updateCard: DesktopUpdate.Banner?
    var essentials: [Shell.EssentialRow]?
    /// Shell+Capture.swift; the page whose link Share… offers.
    var capture: CaptureState?
    var portrait: PortraitState?
    var shares: UUID?
    var shareCra: ShareCraState?
    /// It comes up as Cra starts (LaunchShimmer.plays).
    var launches: Bool?
    /// The open tab's load, in milliseconds since 1970: the loading bar.
    var loadingSince: Double?
    /// DesktopIconTurns: the icons that came, by tab, host and profile.
    var icons: [String: Int]?

    static let windowButtons = DesktopWindowButtons.look(asked: ProcessInfo.processInfo.environment["CRA_WINDOW_BUTTONS"])
}

/// Something for the engine to do now, told as {"run": …}: never part of the state, which can be told twice.
struct EngineOrder: Encodable {
    struct Run: Encodable { var `do`: String; var id: UUID?; var text: String?; var title: String?; var n: Int?; var profile: String? }
    var run: Run
}

/// One window, driven by commands. Its calls into the store are for this window (`within`).
@MainActor
@Observable
final class Shell {
    /// How long a toast stays.
    static let toastTime: TimeInterval = 2.5
    /// One with a button (ShinyToast.visibleFor).
    static let buttonToastTime: TimeInterval = 4.85

    @ObservationIgnored let shared: Shared
    @ObservationIgnored let window: UUID
    @ObservationIgnored let commandBar: CommandBarController
    @ObservationIgnored var useBoth = UseBothPresses()
    /// Where it is, from the screen's top left, and the room on its screen.
    @ObservationIgnored var frame: CGRect?
    @ObservationIgnored var screen: CGRect?
    /// The interface asked for the translations: Shared.publish gives them once.
    var wantsTexts = false
    var renaming: UUID?
    var makingSpace = false
    var hand = SidebarHand()
    var settingsPage: DesktopSettings.Page?
    var settingsQuery = ""
    var settingsLit: SettingsState.Lit?
    /// The one on the right of Settings ▸ Profiles; nil: Default.
    var settingsProfile: UUID?
    var syncNotice: String?
    var showsBlockLists = false
    var showsKeepActive: DesktopKeepActive.List?
    /// Two fingers over the page around a Peek.
    var peekSwipe = PeekSwipe()
    /// Two fingers across a Little Window's strip.
    var littleSwipe = LittleBarSwipe()
    /// The closed folder whose tabs are listed beside it (Shell+Previews.swift), and whether its field took the page's keys.
    var folderPreview: UUID?
    var previewTookKeys = false
    /// The favorite or pinned tab whose card is asked for.
    var sitePreview: UUID?
    /// The file being chosen is a block list (Block lists ▸ Choose File…), and not a page to open.
    var picksList = false
    /// The tab the switcher brought from another space [TabSwitcherRing], while it is the open one.
    var switcherRing: UUID?
    var showsQuickActions = false
    var showsRoutes = false
    var quickActionProblem: String?
    var quickActionsTaken = 0
    var showsEssentials = false
    var sharesCra = false
    var launches = false
    var staysOnTop = false
    /// It is about to fill the screen, as it did when Cra quit.
    @ObservationIgnored var fillsScreen = false
    /// The command runs from its keys.
    @ObservationIgnored var pressed = false
    var showsLinkHandlers = false
    var showsApps = false
    /// Settings ▸ Extensions: the one Share across Profiles… is open for, in the profile it was set up in.
    var sharingExtension: (id: String, home: String)?
    var extensionProblem: String?
    var showsWatches = false
    var notifyMe: NotifyMe?
    /// The import window, while it is open.
    var importFlow: ImportFlow?
    var asking: Asking?
    /// What the sheet's second field had as its button was pressed.
    @ObservationIgnored var dialogAddress = ""
    /// Its "Never show me this again.".
    @ObservationIgnored var dialogSuppressed = false
    var home = HomeTurn()
    @ObservationIgnored var asked = 0
    /// The page whose picture tool asked for a file.
    @ObservationIgnored var easelPicking: UUID?
    /// Why the last address in Your lists wasn't taken.
    var blockListProblem: String?
    var blockListsTaken = 0
    var switcher: Switcher?
    /// The space whose theme is being edited: previewed, and written as the editor closes.
    var themeEditor: (space: UUID, editor: DesktopThemeEditor)?
    @ObservationIgnored var switcherOpenings = 0
    /// What the open list counts its ages from; nil while it is closed.
    var downloadsNow: Date?
    @ObservationIgnored var readsDownloads = false
    @ObservationIgnored var readsDownloadsAgain = false
    var downloadsMoment = DownloadsMoment()
    var capture: DesktopCapture?
    var portrait: DesktopPortrait?
    var shares: Sharing?
    @ObservationIgnored var captureSettles = 0
    /// The picture of the whole page, or the framed one, on its way to the clipboard.
    @ObservationIgnored var fullCapture: Int?
    var library = DesktopLibrary()
    var peeks = DesktopPeeks()
    var profileDialog: ProfileDialogAsk?
    /// The Boost editor, the page Zap or the picker works on, and the click the picker's menu is for.
    var boost: DesktopBoostEditor?
    var boostPage: UUID?
    var boostPick: (pick: BoostPicker.Pick, menu: BoostState.Pick)?
    @ObservationIgnored var boostTurn = 0
    var pops = 0
    var pageTurn = PageTurn()
    /// The page whose Reader has its Aa menu open.
    var readerMenu: UUID?
    /// The Peek's button a shortcut pressed last.
    var peekPress: PeekState.Press?
    /// The Peek the bar edits the address of.
    @ObservationIgnored var barPeek: UUID?
    @ObservationIgnored var barOver: BarOver?
    @ObservationIgnored var closedPeek: ReopenClosedTab.ClosedPeek?
    var extensions = DesktopExtensions()
    var siteControls = false { didSet { if !siteControls { developerExtensions = false } } }
    /// It is the developer bar's list of extensions that is open.
    var developerExtensions = false
    /// What was typed on a developer bar and left there.
    var addressDraft: DeveloperAddressEdit.Draft?
    /// The page whose developer bar the suggestions are over.
    @ObservationIgnored var barDeveloper: UUID?
    var paneArea: CGSize?
    /// A divider being dragged: written to the store once it is let go.
    var dividerDrag: (split: UUID, start: SplitData, now: SplitData)?
    var paneDrop: SplitDropProposal.Target?
    var slide: PaneSlide?
    /// The empty pane the bar is open to fill.
    @ObservationIgnored var barEmptyPane: UUID?
    /// Changed 30 times a second while the pointer moves, so told by `floatingTurn` when something comes of it.
    @ObservationIgnored var floating = DesktopFloating()
    @ObservationIgnored var toolbar = DesktopFloatingBar()
    /// Where the page is that a bar floats over, and the bar's height.
    @ObservationIgnored var barArea: (page: CGRect, height: Double)?
    var toolbarTurn = 0
    var floatingTurn = 0
    @ObservationIgnored var sheetWasUp = false
    /// A menu hangs from the sidebar.
    @ObservationIgnored var sidebarHeld = false
    var sidebarWidth: Double
    @ObservationIgnored var resizing: SidebarResize?
    @ObservationIgnored var hiddenByResize = false
    var keyRing: SidebarKeyRing.Stop?
    /// Why the last engine added or changed in Settings wasn't taken.
    var engineProblem: String?
    /// A pick that waits for the extension that sets the engine to be turned off.
    var engineWaiting: ChromiumSearchEngine?
    var enginesTaken = 0
    var reveals = 0
    var toastText: ShellState.Toast?
    @ObservationIgnored private var toasts = 0
    /// This is a Little Window; its page, and those of its pages (or a Blank Window's) other windows are about to take.
    var little: DesktopLittle?
    var littlePage: PeekPage?
    /// The profile it loads in, and the address it was opened on.
    var littleProfile: UUID?
    var littleOpened: String?
    var littleLeaving: [PeekPage] = []
    var littleTitle = ""
    /// The size it was last given, not by hand.
    @ObservationIgnored var littleMade: CGSize?
    /// It has been the window in use.
    @ObservationIgnored var littleSeen = false

    init(_ shared: Shared, window: UUID, little start: Shared.LittleStart? = nil) {
        (little, littlePage, littleMade) = (start?.little, start?.page, start?.place.size)
        (littleProfile, littleOpened) = (start?.profile, start?.page?.url)
        self.shared = shared
        self.window = window
        sidebarWidth = SidebarWidth.clamped(shared.store.prefs.sidebarWidth)
        commandBar = CommandBarController(engine: shared.suggestions, store: shared.store)
        // Another window has what was just pinned; the file, a moment later.
        extensions = DesktopExtensions(pins: shared.windows.values.first?.extensions.pins ?? shared.pinsFile.load(or: { .init() }))
        makeBar()
    }

    var store: SidebarStore { shared.store }
    var bindings: KeyBindingRegistry { shared.bindings }
    var systemDark: Bool { shared.systemDark }
    var audible: Set<UUID> { get { shared.audible } set { shared.audible = newValue } }
    var permissions: DesktopPermissions { get { shared.permissions } set { shared.permissions = newValue } }
    var connections: [UUID: ConnectionSecurity.Status] { get { shared.connections } set { shared.connections = newValue } }
    var pageNavs: [UUID: PageNav] { get { shared.pageNavs } set { shared.pageNavs = newValue } }
    var incognito: Bool { little == nil && store.window(window).isIncognito }
    var downloads: DesktopDownloads {
        get { incognito ? shared.incognitoDownloads : shared.downloads }
        set { if incognito { shared.incognitoDownloads = newValue } else { shared.downloads = newValue } }
    }
    var sidebarVisible: Bool { store.window(window).sidebarVisible }

    /// Runs `body` with this window as the store's, then gives the one in use its place back, unless `body` went to another.
    func within<T>(_ body: () -> T) -> T {
        let before = store.activeWindowID, normal = store.lastNormalWindowID
        // The store has no Little Window: its commands are for the browser window used last (useNormalWindow).
        if little != nil {
            guard store.isStandalone(window: before) else { return body() }
            store.activeWindowID = normal
            defer { if store.activeWindowID == normal { store.activeWindowID = before } }
            return body()
        }
        guard before != window else { return body() }
        store.activeWindowID = window
        defer {
            if store.activeWindowID == window {
                // The store takes a normal window made active for the last one used.
                store.activeWindowID = normal
                store.activeWindowID = before
            }
        }
        return body()
    }

    /// Tells the engine to do something, before the state that follows from it.
    func order(_ verb: String, id: UUID? = nil, text: String? = nil, n: Int? = nil) {
        shared.order(verb, id: id, text: text, n: n, in: window)
    }

    /// Where a window opened from this one goes (NewWindowPlacement, whose y goes up).
    var cascaded: CGRect? {
        func up(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: -r.maxY, width: r.width, height: r.height) }
        return NewWindowPlacement.of(source: frame.map(up), sourceFullScreen: false, screen: screen.map(up), defaultSize: .zero).frame.map(up)
    }

    func toast(_ text: String, shows tab: UUID? = nil, updates: Bool = false, saves: Int? = nil) {
        toasts += 1
        let n = toasts
        toastText = .init(n: n, text: text, tab: tab, updates: updates ? true : nil, saves: saves)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(saves == nil ? Self.toastTime : Self.buttonToastTime))
            if self?.toastText?.n == n { self?.toastText = nil }
        }
    }

    /// View ▸ Appearance's Light or Dark, nil on Automatic; and what the window shows.
    var forcedDark: Bool? { store.settings.websiteAppearance.forcesDark }
    var shownDark: Bool { forcedDark ?? systemDark }

    var state: ShellState {
        if let little = littleState { return state(of: little) }
        let nav = shownPage.flatMap { pageNavs[$0] } ?? PageNav()
        let panes = store.selectedTabID.map(store.paneTabIDs) ?? []
        let top = DesktopSidebarTop(toolbarShown: store.settings.showToolbar, splitShown: panes.count > 1, developer: isDeveloper(store.selectedTab))
        return ShellState(window: window, incognito: incognito, standalone: store.isStandalone(window: window),
                          elsewhere: panes.filter { shared.holders[$0].map { $0 != window } ?? false && !isEasel($0) },
                          focusedSpace: store.focusedSpaceID, spaces: store.pagedSpaces(window: window).map { space in
            ShellState.SpaceRow(id: space.id, title: space.title, emoji: space.emoji, symbol: space.symbol, image: Self.picture(space.iconImage), tinted: space.tintsIconImage ? true : nil, profile: space.profileID, palette: DesktopPalette(theme: space.theme, pageColor: pageTint(of: space.id), systemDark: systemDark, forcedDark: forcedDark, incognito: incognito),
                                selectedTab: store.selectedTabID(in: space.id),
                                favoritesList: space.favoritesContainerID, pinnedList: space.pinnedContainerID,
                                todayList: space.todayContainerID,
                                favorites: rows(space.favoritesContainerID), pinned: rows(space.pinnedContainerID),
                                today: rows(space.todayContainerID), liveFolders: liveFolderKinds(in: space.id), menu: menu(of: space), containers: containerMenu(of: space), headerHidden: store.hidesSpaceHeader(space.id) ? true : nil, places: places(in: space))
        }, pluginIcons: pluginIcons, sidebar: sidebarVisible || library.page != nil, sidebarWidth: sidebarWidth, floating: floatingState, tracks: floating.tracks || floatBar != nil, floatBar: floatBar, ring: ringState, folderPreview: folderPreviewState, folderPreviews: store.settings.folderPreviews ? true : nil, sitePreview: sitePreviewState, meeting: meetingState, switcherRing: switcherRing, reveals: reveals,
           bar: barState, toast: toastText,
           renaming: renaming.flatMap { store.item($0) == nil && store.space($0) == nil ? nil : $0 }, makingSpace: makingSpace, switcher: switcherState, settings: settingsState,
           theme: themeEditor.map { DesktopThemeEditorLook($0.editor, systemDark: shownDark) }, forcedDark: forcedDark, permission: permissionState, downloads: downloadsState, siteControls: siteControlsState, developerExtensions: developerExtensionsState, notifyMe: notifyMeState, watches: store.settings.notifyMe && !incognito ? true : nil,
           panes: panesState, loosePins: loosePins, library: libraryState, peek: peekState, peeks: peeks.all.map { .init(id: $0.id, url: $0.url, profile: profileFolder(of: $0.source)) } + littleLeaving, importing: importFlow?.state(systemDark: systemDark), dialog: asking.map { $0.dialog.look(held: $0.held) }, profiles: profileRows, profileDialog: profileDialogState, pops: pops, home: homeState, easels: easelStates, easelShrink: store.activeWindowID == window ? shared.easelShrink : nil, slide: slide, boost: boostState, boosted: isBoosted ? true : nil, page: pageExtras, back: goesBack(shownPage, nav), forward: nav.forward, loading: nav.loading,
           hidesDock: store.hidesSpaceIcons(store.focusedSpaceID) ? true : nil, cards: store.settings.folderCards ? true : nil, moveTo: moveTargets,
           newTabBelow: store.settings.newTabButtonAtTop ? nil : true, look: appearance, favoritesPerRow: store.settings.favoritesPerRow > FavoritesLayout.arcPerRow ? store.settings.favoritesPerRow : nil,
            stretchesFavorites: store.settings.stretchLastFavoritesRow ? true : nil, swipeOff: store.settings.swipeBetweenSpaces ? nil : true, tabCards: store.settings.tabHoverCard ? true : nil, tipKeys: tipKeys, picks: picksState, groups: groupsState, player: playerState, fullScreen: store.window(window).fullScreen ? true : nil, addressInBar: top.address ? nil : true, navigationInBar: top.navigation ? nil : true, refreshMenu: top.refreshMenu ? true : nil,
           appMenu: appMenu, reloadMenu: reloadMenu, editAddress: editAddress, update: updateWindow, updateCard: incognito ? nil : shared.updates.banner, essentials: essentials, capture: captureState, portrait: portraitState, shares: sharesState, shareCra: sharesCra ? .init() : nil, launches: launches ? true : nil, loadingSince: store.selectedTabID.flatMap { pageNavs[$0]?.since }, icons: shared.icons.turns)
    }

    /// A Little Window's: no tabs, and the space "Open in" names for its colours.
    private func state(of little: LittleState) -> ShellState {
        let nav = littlePage.flatMap { pageNavs[$0.id] } ?? PageNav(), space = store.space(littleTarget) ?? store.focusedSpace
        return ShellState(window: window, incognito: false, standalone: true, elsewhere: [], focusedSpace: space.id, spaces: [
            .init(id: space.id, title: space.title, emoji: space.emoji, symbol: space.symbol, image: Self.picture(space.iconImage), tinted: space.tintsIconImage ? true : nil, palette: DesktopPalette(theme: space.theme, systemDark: systemDark, forcedDark: forcedDark, incognito: false),
                  selectedTab: littlePage?.id, favoritesList: space.favoritesContainerID, pinnedList: space.pinnedContainerID, todayList: space.todayContainerID,
                  favorites: [], pinned: [], today: []),
        ], sidebar: false, sidebarWidth: 0, tracks: floatBar != nil, floatBar: floatBar, reveals: 0, bar: barState, toast: toastText, makingSpace: false, forcedDark: forcedDark, permission: permissionState,
           downloads: .init(), peeks: littlePages, little: little, dialog: asking.map { $0.dialog.look(held: $0.held) }, pops: 0, easels: easelStates, page: pageExtras, back: nav.back, forward: nav.forward, loading: nav.loading, capture: captureState, portrait: portraitState, shares: sharesState, icons: shared.icons.turns)
    }

    /// Settings ▸ Design, in this window as it is.
    var appearance: DesktopAppearance? { .of(store.settings, fullScreen: store.window(window).fullScreen, sidebarShown: sidebarVisible || library.page != nil) }

    private func fades(_ item: SidebarItem) -> Bool {
        guard DesktopFade.isOn(store.settings), item.isTab || item.isFolder else { return false }
        _ = shared.loadedTurns
        let open = Set(store.spaces.keys.compactMap { store.selectedTabID(in: $0) }), pinned = store.isPinned(item.id)
        if item.isFolder { return DesktopFade.folder(store.settings, pinned: pinned, tabs: store.tabs(under: item.id).map { (store.hasPage($0.id), open.contains($0.id)) }) }
        return DesktopFade.tab(store.settings, favorite: store.isFavorite(item.id), pinned: pinned, awake: store.hasPage(item.id), open: open.contains(item.id))
    }

    func isEasel(_ tab: UUID) -> Bool { store.item(tab)?.tab.flatMap { Easel.id(fromURL: $0.url) } != nil }

    private func rows(_ parent: UUID) -> [ShellState.Row] { store.children(of: parent).map(row) }

    private func row(_ item: SidebarItem) -> ShellState.Row {
        [item].map {
            var row = ShellState.Row(id: $0.id, title: $0.displayTitle, url: $0.tab?.url, folder: $0.isFolder,
                                     children: $0.isFolder || $0.isSplit ? rows($0.id) : [], expanded: $0.isFolder && store.isExpanded($0.id),
                                     unread: $0.isUnread, audible: audible.contains($0.id), muted: $0.tab?.muted == true,
                                     away: store.isPinned($0.id) && $0.tab.map { $0.liveItemURL == nil && !$0.savedURL.isEmpty && $0.url != $0.savedURL } == true)
            if let key = $0.tab?.customIconKey, let picture = Self.picture(TabIcons.picture(key)) {
                row.icon = picture
                row.inked = TabCustomIcon.followsTheme(key: key) ? true : nil
            }
            if isEasel($0.id) { (row.url, row.easel) = (nil, true) }
            if $0.isTab, $0.title != nil { row.renamed = true }
            if RenamedTabTitle.showsPage(enabled: store.settings.renamedPinnedTabsShowPage, renamed: $0.title != nil, pinned: store.isPinned($0.id), navigatedAway: row.away), let url = $0.tab?.url {
                row.title = TidyTitleRules.arc.tidy($0.pageTitle, url: url)
            }
            if HomePage.rowShowsMark(opens: store.settings.newTabOpens, emptyTab: $0.isEmptyTab, customIcon: $0.tab?.customIconKey != nil) { row.mark = true }
            if $0.isTab { row.profile = profileFolder(of: $0.id) }
            row.container = store.container(ofItem: $0.id).map(DesktopContainers.Entry.init)
            if $0.isTab, shared.capturing.contains($0.id) { row.recording = true }
            row.live = live($0)
            row.tint = tint(of: $0)
            row.off = dimmed($0)
            row.kind = $0.isTabGroup ? "tabs" : $0.isLinkGroup ? "links" : nil
            if $0.isTab, store.hasPage($0.id) { row.awake = true }
            if let hex = $0.tab?.tileColor, HexColor.components(hex) != nil, store.isFavorite($0.id) { row.tile = hex }
            if fades($0) { row.faded = true }
            row.badge = unreadBadge($0).map { [FavoriteBadge.color($0, dark: false), FavoriteBadge.color($0, dark: true)] }
            row.badges = badges($0)
            if previewKind($0) != nil { row.previews = true }
            row.calendar = calendarMenu($0)
            row.countdown = countdown($0)
            if $0.isFolder, !row.expanded { row.count = store.tabs(under: $0.id).count }
            row.liveIcon = liveIcon($0)
            row.subtitle = $0.tab?.sidebarSubtitle(developerMode: false)
            if let split = $0.split {
                let named = $0.title != nil || split.icon != SpaceIcon.none
                if $0.title == nil { row.title = L10n.plural("%lld Tabs", one: "%lld Tab", $0.children.count) }
                row.split = .init(vertical: split.orientation == .vertical, named: named, name: $0.title, emoji: split.emoji, symbol: split.symbol,
                                  full: $0.children.count >= store.splitPaneLimit, last: split.focusTabID.flatMap(Set($0.children).contains) == true ? split.focusTabID : nil)
            }
            if $0.isFolder {
                let look = FolderIconLook.drawn($0, enabled: store.settings.moreFolderIcons)
                row.look = .init(icon: look.pick?.pickerID, alone: look.replacesFolder ? true : nil, style: $0.folderIcon, logo: logo(of: $0), picks: iconPicks($0))
                if !row.expanded {
                    let folder = $0.id
                    if store.settings.showLoadedTabsInClosedFolders { _ = shared.loadedTurns }
                    // The page's tab, and with Show loaded tabs in closed folders each that has a page.
                    let shown = FolderPeek.shown(peeked: store.peekedTabs(in: folder, window: window).map(\.id), showsLoaded: store.settings.showLoadedTabsInClosedFolders,
                                                 isLoaded: store.hasPage) { store.tabs(under: folder).map(\.id) }
                    let peeked = shown.compactMap(store.item).compactMap { tab in
                        tab.parentID.map { list in ShellState.Row.Peeked(row: self.row(tab), list: list, index: store.children(of: list).firstIndex { $0.id == tab.id } ?? 0) }
                    }
                    row.peeked = peeked.isEmpty ? nil : peeked
                }
            }
            return row
        }[0]
    }

    func run(_ command: ShellCommand) -> Bool {
        if let ran = run(page: command) ?? run(asks: command) { return ran }
        if command.do == .pageCapturing, let id = command.id { shared.captures(id, command.on == true) }
        if [.pageMedia, .pageControls, .pictureMinimized].contains(command.do) { return shared.media(command) }
        if [.pageIcon, .iconsTaken, .iconPage, .iconFetched].contains(command.do) { return shared.siteIcon(command) }
        if command.do == .iconWanted { return wantIcon(command) }
        if command.do == .memory { return shared.memory(command) }
        if command.do == .keepsActive { return shared.keepsActive(command) }
        // Any window's page, a tab's or not.
        if command.do == .pageChanged, let id = command.id, let url = command.url {
            shared.moved(id, to: url)
            shared.liveFoldersSaw(id, at: url)
        }
        if let ran = run(little: command) { return ran }
        if let id = command.id, peeks[id] != nil, let ran = run(peekPage: command, id) { return ran }
        if ![.pointer, .fetches, .fetched, .hiddenPage, .rulesTaken, .pageCommitted, .pageGone, .popupOpens, .pageChanged, .pageAudible, .evaluated, .pictureFound, .pictureInPicture, .pageNav, .pageCapturing, .paneArea, .download, .downloadRemoved, .downloadStarted, .extensions, .captured, .capture, .activateWindow, .deactivateWindow, .windowFrame].contains(command.do) { tellArchived() }
        switch command.do {
        case .openTab:
            guard let url = command.url, !url.isEmpty else { return false }
            store.createTab(url: url, title: command.title ?? "")
        case .createSpace:
            guard let title = command.title, !title.isEmpty else { return false }
            makingSpace = false
            let made = store.createSpace(title: title, emoji: command.emoji ?? "")
            if !hand.forNewSpace.isEmpty { move(hand.forNewSpace, toSpace: made.id) }
            hand.forNewSpace = []
        case .cancelSpace: (makingSpace, hand.forNewSpace) = (false, [])
        case .picks: return run(picks: command)
        case .perform:
            guard let id = command.title, offers(id) else { return false }
            perform(id)
        case .barQuery, .barMove, .barHover, .barScrolled, .barPick, .barReturn, .barTab, .barLeaveScope, .barEscape, .barDelete, .barClose:
            return run(bar: command)
        case .switcherHover:
            guard let n = command.n, switcher?.tabs.indices.contains(n) == true else { return false }
            switcher?.selected = n
        case .switcherPick: commitSwitcher(at: command.n)
        case .switcherCancel: switcher = nil
        case .openSettings, .closeSettings, .setSetting, .settingsSearch, .folderPicked, .setShortcut, .setShortcutPriority, .resetShortcut, .resetShortcuts:
            return run(settings: command)
        case .setIcon, .tintIcon: return run(icon: command)
        case .texts: wantsTexts = true
        case .quit:
            guard !isOnboarding else { return false }
            quit()
        case .spaceEngine: return command.id.map { setEngine(command.title, ofSpace: $0) } ?? false
        case .setProfile, .newProfile, .profileDialog, .profile, .profileSettings: return run(profiles: command)
        case .openTheme, .closeTheme, .theme: return run(theme: command)
        case .dialog, .installAsked, .installWithdrawn: return run(dialog: command)
        case .home: return run(home: command)
        case .easel: return run(easel: command)
        case .easelLive: return shared.easelLive(command, from: self)
        case .filePicked: return command.path.flatMap(pickedForEasel) ?? picked(file: command.path)
        case .pictureFound, .pictureInPicture: return shared.picture(command)
        case .evaluated: return shared.answered(command)
        case .liveFolder: return run(liveFolder: command)
        case .update: return run(update: command)
        case .fetches, .fetched: return shared.fetched(command)
        case .permissionAsked, .permissionWithdrawn, .permission: return run(permission: command)
        case .download, .downloadRemoved, .downloadsOpen, .downloadAct, .downloadStarted, .downloadRenamed: return run(downloads: command)
        case .extensions, .siteControls, .extensionAct, .siteAct: return run(siteControls: command)
        case .paneArea, .pageNav, .divider, .paneAct, .paneDrag, .paneDrop, .paneMove, .combine: return run(split: command)
        case .outsideLink:
            guard let url = command.url, !url.isEmpty else { return false }
            if DesktopLittle.isCommand(url) { shared.openLittle(nil, from: self) } else if DesktopBoosts.isLink(url) { offerBoost(url) } else if ContainerLink.isLink(url) { offer(containerLink: url) } else if DesktopEasels.isLink(url) { offerEasel(url) } else { shared.openOutside(url, from: self) }
        case .little, .pageEnded, .swipesBack, .pageAnswered, .lastCloses, .pagePopups, .linkHover, .findFound, .pageZoomed, .pageHistory, .appAsked, .page, .openLinkInLittle, .pageAsked, .pageAskGone, .passwordAsked, .passwordAskGone, .secureDNS, .pageTook, .fullscreenEscape: return false
        case .linkOpens, .peekFrom, .peekFound, .peekGoes, .pageCapturing, .peek: return run(peek: command)
        case .openLinkInSplit:
            guard let url = command.url, !url.isEmpty else { return false }
            return openInSplit(url: url, from: command.id)
        case .historyFound:
            guard let id = command.id else { return false }
            return historyFound(id, command.rows ?? [])
        case .act:
            guard let id = command.id, let name = command.title else { return false }
            return act(name, on: id, to: command.url.flatMap(UUID.init))
        case .takeKeys: order("focusInterface")
        case .renameItem:
            renaming = nil
            if command.on == true { order("focusPage") }
            guard let id = command.id else { return false }
            let title = command.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if var space = store.space(id) {
                if !title.isEmpty {
                    space.title = title
                    store.updateSpace(space)
                }
            } else if store.item(id) == nil { return false } else if command.title != nil { store.rename(id, to: title.isEmpty ? nil : title) }
        case .toggleFolder:
            guard let id = command.id, store.item(id)?.isFolder == true else { return false }
            store.setExpanded(id, !store.isExpanded(id))
        // `url`: the list's or the folder's id. `n`: the place in it, the end when there is none.
        case .moveItem:
            guard let id = command.id, store.item(id) != nil, let into = command.url.flatMap(UUID.init), store.item(into) != nil else { return false }
            return drop(id, in: into, at: command.n, copying: command.on == true)
        case .dropLink: return drop(link: command)
        case .tearOff:
            guard let id = command.id, let x = command.x, let y = command.y else { return false }
            return shared.tearOff(id, at: CGPoint(x: x, y: y), from: self)
        case .dropOnSpace:
            guard let id = command.id, store.item(id) != nil, let space = command.url.flatMap(UUID.init) else { return false }
            return drop(id, onSpace: space)
        case .focusSpace:
            guard let id = command.id, store.space(id) != nil else { return false }
            store.focusSpace(id)
        case .systemDark:
            guard let on = command.on else { return false }
            // Chrome draws its own pages dark in incognito, whatever the system is.
            if !incognito { shared.systemDark = on }
        case .activateWindow:
            shared.activated = window
            shared.became(active: true)
        case .deactivateWindow: shared.became(active: false)
        case .windowFrame where command.on == true:
            fillsScreen = false
            if !store.window(window).fullScreen { store.updateWindow(window) { $0.fullScreen = true } }
        case .windowFrame:
            // Its first place, before it fills the screen again, doesn't count.
            if !fillsScreen, store.window(window).fullScreen { store.updateWindow(window) { $0.fullScreen = false } }
            guard let x = command.x, let y = command.y, let width = command.width, let height = command.height else { return false }
            let now = CGRect(x: x, y: y, width: width, height: height)
            frame = now
            if let s = command.screen, s.count == 4 { screen = CGRect(x: s[0], y: s[1], width: s[2], height: s[3]) }
            let text = NSStringFromRect(now)
            if store.window(window).frame != text { store.updateWindow(window) { $0.frame = text } }
        case .openBar: if homeShown { if !commandBar.isOpen { openBar(.newTab, fromHome: true) } } else { openBar(.newTab) }
        case .rulesTaken:
            guard let id = command.id, let on = command.on else { return false }
            ChromiumFilterLists.answered(id, applied: on)
        // The module came while Cra runs, and Linux loads it as Cra starts.
        case .videosReady: toast(L10n.tr("Netflix and other protected videos play once Cra restarts"))
        case .pageCommitted:
            guard let id = command.id, let url = command.url else { return false }
            shared.committed(id, url: url)
        case .pageGone:
            guard let id = command.id else { return false }
            shared.pages[id] = nil
            shared.shown.remove(id)
            shared.loadedTurns += 1
            if shared.capturing.contains(id) { shared.capturing.remove(id) }
            shared.pictures.gone(id)
            shared.mediaGone(id)
            shared.sleep.gone(id)
            shared.reclaimSoon()
            shared.pageWent(id)
        case .popupOpens:
            guard let url = command.url, let opener = command.path else { return false }
            return BlockLists.shared.blocksPopup(url: url, opener: opener)
        case .blockLists: return run(blockLists: command)
        case .player: return run(player: command)
        case .keepActive: return run(keepActive: command)
        case .pageMedia, .pageControls, .pictureMinimized, .memory, .keepsActive, .pageIcon, .iconsTaken, .iconPage, .iconFetched, .iconWanted: return false
        case .capture, .portrait, .captured, .captureDrawn, .captureKept, .captureImage: return run(capture: command)
        case .share: return run(share: command)
        case .linkHandlers: return run(linkHandlers: command)
        case .reader: return run(reader: command)
        case .apps, .appLink: return run(apps: command)
        case .extensionList: return run(extensionList: command)
        case .containers: return run(containers: command)
        case .notifyMe, .mayRead, .notified: return run(watch: command)
        case .routes: return run(routes: command)
        case .quickActions: return run(quickActions: command)
        case .appIcon: return run(appIcon: command)
        case .memberCard: return run(memberCard: command)
        case .shareCra: return run(shareCra: command)
        case .launched: launches = false
        case .address: return run(address: command)
        case .importing: return run(importing: command)
        case .engineVersion:
            shared.engineVersion = command.title
            AppIcon.apply()
        case .defaultBrowser:
            shared.isDefaultBrowser = command.on == true
            shared.knowsDefaultBrowser = true
            if shared.homeSetsDefault, command.on == true { store.settings.homePage.choseCraAsDefault() }
            shared.homeSetsDefault = false
            importFlow?.onboarding?.isDefault = command.on == true
        case .windowMade:
            shared.windowsFloat = command.on == true
            if store.window(window).fullScreen {
                fillsScreen = true
                order("fillScreen")
            }
        case .clipboard: paste(command)
        case .essentials:
            showsEssentials = false
            if command.title == "all" { open(settings: .shortcuts) } else { order("focusPage") }
        case .historyTaken:
            guard let n = command.n else { return false }
            shared.historyTaken(n)
        case .credentialsTaken:
            guard let id = command.id, let on = command.on else { return false }
            return shared.credentialsTaken(id, on)
        case .barArea: return barArea(command)
        case .pointer, .pointerAway, .sidebarHold, .sidebarResize: return run(floating: command)
        case .ring:
            guard let key = command.title else { return false }
            ringKey(key)
        case .library: return run(library: command)
        case .boost: return run(boost: command)
        case .searchEngines, .engine: return run(engines: command)
        case .ringEnd: keyRing = nil
        case .folderPreview: return run(folderPreview: command)
        case .sitePreview: return run(sitePreview: command)
        case .meeting: return run(meeting: command)
        case .hiddenPage: return HiddenPage.told(command)
        case .reopenTab:
            return reopenClosed()
        case .selectTab, .closeTab, .pinTab, .unpinTab, .favoriteTab, .pageChanged, .pageAudible:
            guard let id = command.id, store.item(id)?.isTab == true else { return false }
            return run(command, tab: id)
        }
        return true
    }

    private func run(_ command: ShellCommand, tab id: UUID) -> Bool {
        switch command.do {
        // `on`: Chromium went there itself, as "back to tab" does.
        case .selectTab:
            if command.on != true { clearPicks(anchor: id) }
            switcherRing = nil
            store.selectTab(id, in: command.on == true ? shared.pictures.home(of: id) : nil)
        case .closeTab:
            hand.picks.picks.remove(id)
            close(id)
        case .pageChanged:
            if let secure = command.on, let cert = command.x, let content = command.y {
                connections[id] = .init(secureConnection: secure, certStatus: UInt(cert), contentStatus: UInt(content))
            }
            store.updateTab(id, url: command.url, title: command.title)
        case .pageAudible: shared.heard(id, command.on == true)
        case .favoriteTab: store.isFavorite(id) ? store.removeFromFavorites(id) : store.addToFavorites(id)
        case .pinTab: store.pinTab(id)
        case .unpinTab: store.unpinTab(id)
        default: return false
        }
        return true
    }
}

@_cdecl("cra_shell_locale")
public func craShellLocale(_ out: UnsafeMutablePointer<CChar>?, _ size: Int32) -> Int32 {
    MainActor.assumeIsolated {
        guard let locale = DesktopTexts.chromium, let out, locale.utf8.count < size else { return 0 }
        for (n, byte) in (Array(locale.utf8) + [0]).enumerated() { out[n] = CChar(bitPattern: byte) }
        return 1
    }
}

@MainActor private var engineText: UnsafeMutablePointer<CChar>?

@_cdecl("cra_shell_text")
public func craShellText(_ english: UnsafePointer<CChar>) -> UnsafePointer<CChar> {
    nonisolated(unsafe) let english = english
    nonisolated(unsafe) var told = english
    MainActor.assumeIsolated {
        let text = Array(L10n.lookup(String(cString: english)).utf8CString)
        let kept = UnsafeMutablePointer<CChar>.allocate(capacity: text.count)
        kept.initialize(from: text, count: text.count)
        engineText?.deallocate()
        engineText = kept
        told = UnsafePointer(kept)
    }
    return told
}

@_cdecl("cra_shell_start")
public func craShellStart(_ listener: @escaping ShellListener, _ context: UnsafeMutableRawPointer?) -> Int32 {
    nonisolated(unsafe) let context = context
    return MainActor.assumeIsolated {
        guard Shared.running == nil else { return 0 }
        // The engine has one process for a data folder.
        CraLog.startSession(owner: true)
        // Before any text is made: some is kept.
        DesktopTexts.install()
        // Deleted profiles' folders, before Chromium opens them.
        ProfileCleanup.run()
        Shared.running = Shared { window, json in (window?.uuidString ?? "").withCString { window in json.withCString { listener(context, window, $0) } } }
        // First: the others order the engine by what it sets.
        Shared.running?.startBlocking()
        Shared.running?.startSleep()
        Shared.running?.watchDarkWebsites()
        Shared.running?.watchPageAsks()
        Shared.running?.startImports()
        Shared.running?.startLiveFolders()
        Shared.running?.startSitePreviews()
        return 1
    }
}

@_cdecl("cra_shell_window")
public func craShellWindow(_ incognito: Int32, _ id: UnsafeMutablePointer<CChar>, _ frame: UnsafeMutablePointer<Double>) -> Int32 {
    let made: (String, CGRect, Bool)? = MainActor.assumeIsolated {
        guard let shared = Shared.running else { return nil }
        let (shell, fresh) = shared.open(incognito: incognito != 0)
        shared.publish()
        return (shell.window.uuidString, shared.place(of: shell), fresh)
    }
    guard let made else { return 0 }
    made.0.withCString { _ = strcpy(id, $0) }
    for (n, value) in [made.1.minX, made.1.minY, made.1.width, made.1.height].enumerated() { frame[n] = Double(value) }
    return made.2 ? 2 : 1
}

@_cdecl("cra_shell_window_closed")
public func craShellWindowClosed(_ window: UnsafePointer<CChar>) {
    let id = UUID(uuidString: String(cString: window))
    MainActor.assumeIsolated {
        guard let shared = Shared.running, let id else { return }
        shared.closed(id)
        shared.publish()
    }
}

@_cdecl("cra_shell_send")
public func craShellSend(_ window: UnsafePointer<CChar>?, _ json: UnsafePointer<CChar>) -> Int32 {
    let data = Data(String(cString: json).utf8)
    nonisolated(unsafe) let window = window
    return MainActor.assumeIsolated {
        guard let command = try? JSONDecoder().decode(ShellCommand.self, from: data) else { return 0 }
        // Before the first window too: a folder may be read as Cra starts.
        if [.fetches, .fetched].contains(command.do), let shared = Shared.running, shared.current == nil { return shared.fetched(command) ? 1 : 0 }
        if command.do == .hiddenPage, Shared.running?.current == nil { return HiddenPage.told(command) ? 1 : 0 }
        let quiet = command.do == .pointer || command.do == .linkHover || Shared.running?.answersScreen(command) == true
        return Shared.enter(window, or: 0, telling: !quiet) { $0.run(command) ? 1 : 0 }
    }
}

@_cdecl("cra_shell_open")
public func craShellOpen(_ window: UnsafePointer<CChar>?, _ url: UnsafePointer<CChar>, _ opener: UnsafePointer<CChar>?, _ select: Int32,
                         _ id: UnsafeMutablePointer<CChar>) -> Int32 {
    let url = String(cString: url), opener = opener.flatMap { UUID(uuidString: String(cString: $0)) }
    nonisolated(unsafe) let window = window
    let made: String? = MainActor.assumeIsolated {
        // The Little Window's address is a command, not a page.
        url.isEmpty || DesktopLittle.isCommand(url) ? nil : Shared.enter(window, or: nil) { $0.adoptPage(url: url, opener: opener, select: select != 0).uuidString }
    }
    guard let made else { return 0 }
    made.withCString { _ = strcpy(id, $0) }
    return 1
}

@_cdecl("cra_shell_key")
public func craShellKey(_ window: UnsafePointer<CChar>?, _ code: Int32, _ modifiers: Int32, _ phase: Int32) -> Int32 {
    nonisolated(unsafe) let window = window
    return MainActor.assumeIsolated {
        guard let phase = Shell.KeyPhase(rawValue: phase) else { return 0 }
        return Shared.enter(window, or: 0) { shell in
            let inField = modifiers & 16 != 0, modifiers = modifiers & 15
            shell.pageTurn.link.holds(Int(modifiers))
            if phase == .released {
                shell.released(modifiers: Int(modifiers))
                return 0
            }
            // Its keys come before the page and before any other command.
            if shell.switcher != nil {
                if phase != .afterPage { shell.switcherKey(code: Int(code), modifiers: Int(modifiers)) }
                return 1
            }
            if code == 27, modifiers == 0, shell.escapeFloating() { return 1 }
            if code == 27, modifiers == 0, phase != .afterPage, shell.asking == nil, !shell.picks.isEmpty {
                shell.clearPicks()
                return 1
            }
            if code == 27, modifiers & 7 == 0, let taken = shell.escapePeek(phase, isRepeat: modifiers & 8 != 0) { return taken ? 1 : 0 }
            // Escape leaves Reader before the page under it hears of it.
            if code == 27, modifiers == 0, phase != .afterPage, shell.asking == nil, !shell.commandBar.isOpen, let read = shell.readPage {
                shell.closeReader(read)
                return 1
            }
            guard let press = DesktopKeys.Press(code: Int(code), ctrl: modifiers & 1 != 0, alt: modifiers & 2 != 0, shift: modifiers & 4 != 0)
            else { return 0 }
            return shell.key(press, phase: phase, isRepeat: modifiers & 8 != 0, inField: inField) ? 1 : 0
        }
    }
}

@_cdecl("cra_shell_pump")
public func craShellPump() -> Double {
    // Never RunLoop's `main`: on Windows, naming it has the loop take the process's window messages, which are Chromium's.
    let next = RunLoop.current.limitDate(forMode: .default)
    // Work queued from another thread has no timer to wait for: look again within 50 ms.
    return min(max(next?.timeIntervalSinceNow ?? 0.05, 0), 0.05)
}

@_cdecl("cra_shell_stop")
public func craShellStop() {
    MainActor.assumeIsolated {
        Shared.running?.stop()
        Shared.running = nil
    }
}
