import CraCore
import Foundation
import Observation

/// What the windows share: the Mac app's own store and what the engine reports. Each window is a `Shell`.
@MainActor
@Observable
final class Shared {
    static var running: Shared?

    @ObservationIgnored let store = SidebarStore()
    @ObservationIgnored let sync: SettingsSyncService
    @ObservationIgnored let updates = Updates()
    @ObservationIgnored var leaving: Task<Void, Never>?
    @ObservationIgnored let bindings = KeyBindingRegistry.shared
    @ObservationIgnored let suggestions: SuggestionEngine
    @ObservationIgnored var archived = AutoArchiveNotice()
    @ObservationIgnored let downloadsFile = JSONStore<[DownloadList.Entry]>("downloads.json")
    @ObservationIgnored let pinsFile = JSONStore<PinnedExtensions>("pinned-extensions.json")
    @ObservationIgnored let sharedFile = JSONStore<SharedExtensions>("shared-extensions.json")
    @ObservationIgnored let containerFile = JSONStore<ContainerExtensions>("container-extensions.json")
    @ObservationIgnored var historySearch: (id: UUID, done: ([[String: Any]]) -> Void)?
    var systemDark = false
    var audible: Set<UUID> = []
    /// The pages that use the camera or microphone.
    var capturing: Set<UUID> = []
    @ObservationIgnored var pictures = DesktopPictureInPicture()
    /// The sidebar's player (Shell+Player.swift), and each page's sound as it is, before its speaker's two seconds more.
    var player = DesktopPlayer()
    @ObservationIgnored var sounds: [UUID: AudibleHold] = [:]
    @ObservationIgnored var quiets: [UUID: Int] = [:]
    @ObservationIgnored var soundTurns = 0
    /// Tabs put to sleep (Shell+Sleep.swift), how short of memory the computer is, and what each profile's Chrome was told.
    @ObservationIgnored var sleep = DesktopTabSleep()
    @ObservationIgnored var pressure = PerfSystemSample.Pressure.normal
    @ObservationIgnored var reclaims = 0
    @ObservationIgnored var keptActive: [String: Set<String>] = [:]
    /// What pages were asked, by number (Shell+Boosts.swift).
    @ObservationIgnored var asks: [Int: (String) -> Void] = [:]
    @ObservationIgnored var asked = 0
    /// The folders of Library ▸ Media the engine was told.
    @ObservationIgnored var mediaTold: [String] = []
    @ObservationIgnored var downloadPicturesTold: [String] = []
    /// The easels some tab or Peek shows (Shell+Easels.swift), those deleted this session, whose closing tabs must not write one
    /// back, and what Library ▸ Easels lists, read when it is first needed; the turn goes up as any changes.
    var easels: [UUID: OpenEasel] = [:]
    @ObservationIgnored var easelsDeleted: Set<UUID> = []
    @ObservationIgnored var easelFiles: [UUID: (easel: Easel, edited: Date)]?
    var easelTurn = 0
    @ObservationIgnored var easelClip: EaselClip?
    /// The captures shown live, by item, with their easel.
    @ObservationIgnored var easelLives: [UUID: UUID] = [:]
    var easelSharing: EaselSharing?
    @ObservationIgnored var easelShares = 0
    var permissions = DesktopPermissions()
    var downloads = DesktopDownloads()
    /// The incognito windows' own, never saved.
    var incognitoDownloads = DesktopDownloads()
    /// Each loaded page's connection, for the Secure pill.
    var connections: [UUID: ConnectionSecurity.Status] = [:]
    var pageNavs: [UUID: PageNav] = [:]
    /// The pages the engine has, by their tab.
    @ObservationIgnored var pages: [UUID: StyledPage] = [:]
    /// The tabs that came on screen, whose page may not have answered yet.
    @ObservationIgnored var shown: Set<UUID> = []
    /// Goes up as a page comes or goes, for what lists the loaded tabs.
    var loadedTurns = 0
    /// The pages asked "Leave site?", and the pop-ups Chromium holds back (Shell+Page.swift).
    @ObservationIgnored var leaves = DesktopPageLeaves()
    var popups: [UUID: BlockedPopups] = [:]
    var popupsAllowed: Set<UUID> = []
    /// What pages ask, and Chromium's secure DNS, with what it was just told to (Shell+Asks.swift).
    var pageAsks: [UUID: DesktopPageAsk] = [:]
    /// The error code of each page whose process ended by itself.
    var crashed: [UUID: Int] = [:]
    @ObservationIgnored let started = Date()
    /// Chromium's version, as the engine says it.
    var engineVersion: String?
    var secureDNS: DesktopSecureDNS?
    /// The sites each profile lets open links, by its folder; what each page has taken (the screen, the pointer).
    var linkHandlers: [String: [LinkHandlerSites.Site]] = [:]
    var taken: [UUID: DesktopPageTaken] = [:]
    /// The pages asked whether they still have the screen: the last question's number (`asked`), and the turns it has waited.
    @ObservationIgnored var screenAsks: [UUID: (n: Int, waited: Int)] = [:]
    var reader = DesktopReader()
    /// Every profile's, as Settings lists them, and those shared (Shell+Extensions.swift).
    var extensionList = DesktopExtensionList()
    var sharedExtensions = SharedExtensions()
    /// The containers' (Shell+Containers.swift), and what Cra put there.
    @ObservationIgnored var containerExtensionList = DesktopExtensionList()
    @ObservationIgnored var containerRecord = ContainerExtensions()
    @ObservationIgnored var extensionRefusals = WebStoreRefusals()
    @ObservationIgnored var extensionsAsked: Set<String> = []
    /// The sites installed as apps, every profile's.
    var apps: [InstalledWebApp] = []
    /// What a click on each of the system's notifications opens.
    var notified: [String: [String: String]] = [:]
    @ObservationIgnored var dnsAsked: SecureDNSPrefs?
    /// The icons that came, and the sites asked for theirs (Shell+SiteIcons.swift).
    var icons = DesktopIconTurns()
    @ObservationIgnored var siteIcons = SiteIconQueue()
    @ObservationIgnored var siteIconPages: [String: String] = [:]
    @ObservationIgnored var siteIconAsks: [UUID: SiteIconAsk] = [:]
    /// The windows the engine has, by their session's id.
    var windows: [UUID: Shell] = [:]
    var isDefaultBrowser = false
    /// A window can stay over the others: not on Wayland, whose compositor alone decides.
    var windowsFloat = true
    /// The engine has said so; and the home page's button asked for it.
    var knowsDefaultBrowser = false
    @ObservationIgnored var homeSetsDefault = false
    /// Goes up as Cra is put among the login items or taken off.
    var loginTurns = 0
    var appIconTurns = 0
    /// The last run's windows, on their way as Cra starts.
    @ObservationIgnored var launching: Set<UUID> = []
    /// What the engine told of the profiles it has loaded, by folder.
    var kept: [String: ProfileKept] = [:]
    /// The plugins' requests the engine makes, and whether it does.
    @ObservationIgnored var fetching: [UUID: @Sendable (Int, String, String) -> Void] = [:]
    @ObservationIgnored var engineFetches = false
    /// Goes up as a calendar, a mailbox or a pull request's checks came, and with the time to the next meeting.
    var previewTurn = 0
    @ObservationIgnored var previewObservers: [NSObjectProtocol] = []
    /// Gmail's unread mail, by feed and profile; what card an address has, for none has one.
    var inboxes: [String: GmailPreview.Inbox] = [:]
    @ObservationIgnored var previewCards: [String: Bool] = [:]
    /// Goes up as what live folders say of their age is out of date.
    var liveTurn = 0
    /// Sessions the engine was asked a window for.
    @ObservationIgnored private var coming: [UUID] = []
    @ObservationIgnored var littlesComing: [UUID: LittleStart] = [:]
    @ObservationIgnored var littlesWatched = false
    @ObservationIgnored private var littlePlaces: [UUID: CGRect] = [:]
    /// Of those, the ones that open with the command bar up.
    @ObservationIgnored private var barComing: Set<UUID> = []
    /// Which window has a tab's page (PageElsewhere).
    @ObservationIgnored var holders: [UUID: UUID] = [:]
    /// Just come to the front: the one in use once its call is over.
    @ObservationIgnored var activated: UUID?
    @ObservationIgnored private let tell: (UUID?, String) -> Void
    @ObservationIgnored let encoder = JSONEncoder()
    /// The watch in force: a change seen by an older one was told already.
    @ObservationIgnored private var watch = 0
    @ObservationIgnored private var told: [UUID: Data] = [:]
    @ObservationIgnored private var captures = 0

    init(tell: @escaping (UUID?, String) -> Void) {
        self.tell = tell
        sync = SettingsSyncService(store: store, clock: LiveScheduler.shared)
        suggestions = SuggestionEngine(store: store, bindings: bindings)
        suggestions.extensionCommands = { [weak self] in self?.current?.extensions.commands ?? [] }
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        if let version = updates.updatedTo { store.settings.homePage.noteUpdate(to: version.description) }
        bindings.offers = { [weak self] id in self.map { Shell.offers(id, store: $0.store) } ?? false }
        downloads = DesktopDownloads(entries: downloadsFile.load(or: { [] }))
        if !store.settings.restoreWindows, !updates.restarted { store.keepOnlyActiveWindow() }
        store.hasPage = { [weak self] id in self.map { $0.pages[id] != nil || $0.shown.contains(id) } ?? false }
        sharedExtensions = sharedFile.load(or: { .init() })
        containerRecord = containerFile.load(or: { .init() })
        connectHistory()
        connectProfiles()
        archivePasses()
        startEasels()
        startSync()
    }

    /// The window in use, else any: for what belongs to none.
    var current: Shell? { windows[store.activeWindowID] ?? browsers.values.first ?? windows.values.first }
    /// The windows with a session of the store's: all but the Little Windows.
    var browsers: [UUID: Shell] { windows.filter { $0.value.little == nil } }

    /// A picture's number (Shell+Capture.swift).
    func nextCapture() -> Int {
        captures += 1
        return captures
    }

    func order(_ verb: String, id: UUID? = nil, text: String? = nil, title: String? = nil, n: Int? = nil, in window: UUID, profile: String? = nil) {
        guard let data = try? encoder.encode(EngineOrder(run: .init(do: verb, id: id, text: text, title: title, n: n, profile: profile))) else { return }
        tell(window, String(decoding: data, as: UTF8.self))
    }

    /// For the engine itself, whatever windows it has.
    func tellEngine(_ verb: String, id: UUID? = nil, text: String? = nil, title: String? = nil, n: Int? = nil, profile: String? = nil) {
        guard let data = try? encoder.encode(EngineOrder(run: .init(do: verb, id: id, text: text, title: title, n: n, profile: profile))) else { return }
        tell(nil, String(decoding: data, as: UTF8.self))
    }

    // MARK: Windows

    /// The engine made a window: the session it was asked for, else one of the last run's or a new one. `fresh`: the
    /// engine's own idea, with nothing to show yet.
    func open(incognito: Bool) -> (shell: Shell, fresh: Bool) {
        // Asked for in this order.
        if !incognito, let next = coming.first(where: { id in littlesComing[id] != nil || store.prefs.windows.contains { $0.id == id && !$0.isIncognito } }),
           let start = littlesComing.removeValue(forKey: next) {
            coming.removeAll { $0 == next }
            let shell = Shell(self, window: next, little: start)
            windows[next] = shell
            littlePlaces[next] = start.place
            if start.page == nil { shell.within { shell.openLittleBar() } }
            return (shell, false)
        }
        let first = windows.isEmpty
        let waiting = { (w: WindowSession) in w.isIncognito == incognito && self.windows[w.id] == nil }
        var session: WindowSession, fresh = false
        if let asked = coming.compactMap({ id in store.prefs.windows.first { $0.id == id } }).first(where: waiting) {
            session = asked
            coming.removeAll { $0 == asked.id }
        } else if let left = store.prefs.windows.first(where: waiting) {
            session = left
        } else {
            session = add(incognito: incognito, blank: false, from: current)
            fresh = true
        }
        let shell = Shell(self, window: session.id)
        windows[session.id] = shell
        store.activeWindowID = session.id
        // A fresh install (AppDelegate.needsOnboarding).
        if first, !incognito, !store.settings.hasSeenImportPrompt, store.allTabs().count <= 2 { shell.importFlow = ImportFlow(self, firstRun: true) }
        let launch = LaunchStart.launch(firstRun: shell.importFlow != nil, automaticUpdate: false, withLinks: false)
        if first, !incognito, LaunchStart.startsOnNewTab(enabled: store.settings.startOnNewTab, launch: launch) {
            store.selectTab(nil, window: session.id)
            barComing.insert(session.id)
        }
        if barComing.remove(session.id) != nil { shell.within { shell.openBar(.newTab) } }
        shell.launches = LaunchShimmer.plays(launching: first || launching.remove(session.id) != nil, onboarding: shell.importFlow != nil,
                                             enteringFullScreen: store.window(session.id).fullScreen, reduceMotion: false)
        if first, !incognito { loadPinnedTabs(in: session.id) }
        // The last run's others.
        if first, !incognito {
            for w in store.prefs.windows where w.id != session.id && !coming.contains(w.id) && !w.isIncognito {
                coming.append(w.id)
                launching.insert(w.id)
                order("newWindow", in: session.id)
            }
        }
        return (shell, fresh)
    }

    /// AppDelegate.loadPinnedTabsAtLaunch: one every 0.2 s, from a second after the first window.
    private func loadPinnedTabs(in window: UUID) {
        guard store.settings.loadPinnedTabsOnLaunch else { return }
        let ids = PinnedLaunchLoad.tabs(in: store.orderedSpaces.flatMap { [$0.favoritesContainerID, $0.pinnedContainerID] }) { store.item($0) }
        for (i, id) in ids.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1 + Double(i) * 0.2) { [weak self] in
                guard let self, store.settings.loadPinnedTabsOnLaunch, pages[id] == nil, store.item(id) != nil, windows[window] != nil else { return }
                order("load", id: id, in: window)
            }
        }
    }

    /// Where a new window goes; nothing: anywhere.
    func place(of shell: Shell) -> CGRect {
        shell.little != nil ? littlePlaces.removeValue(forKey: shell.window) ?? .zero : store.window(shell.window).frame.map(NSRectFromString) ?? .zero
    }

    /// The engine is asked for a window, `id`'s.
    func ask(for id: UUID, in window: UUID) {
        coming.append(id)
        order("newWindow", in: window)
    }

    /// AppDelegate.openNewWindow: New Window, New Incognito Window and Blank Window; `url`: with that page, not the bar.
    func newWindow(incognito: Bool = false, blank: Bool = false, from source: Shell, url: String? = nil) {
        if !incognito, !blank, let hidden = hiddenWindow {
            if let url { store.createTab(url: url, select: true, window: hidden, fresh: true) }
            return bring(hidden, from: source)
        }
        let session = add(incognito: incognito, blank: blank, from: source)
        coming.append(session.id)
        if let url { store.createTab(url: url, in: store.focusedSpaceID(window: session.id), select: true, window: session.id, fresh: true) } else { barComing.insert(session.id) }
        order(incognito ? "newIncognitoWindow" : "newWindow", in: source.window)
    }

    /// The last normal window, closed but kept, when no other is open.
    private var hiddenWindow: UUID? {
        guard !browsers.keys.contains(where: { !store.isStandalone(window: $0) }) else { return nil }
        return store.prefs.windows.first { !store.isStandalone(window: $0.id) }?.id
    }

    private func add(incognito: Bool, blank: Bool, from source: Shell?) -> WindowSession {
        let space = source.flatMap { $0.little == nil ? store.focusedSpaceID(window: $0.window) : nil } ?? store.focusedSpaceID(window: store.lastNormalWindowID)
        let frame = source?.cascaded.map(NSStringFromRect), profile = store.profileID(space: space)
        return incognito ? store.addIncognitoWindow(frame: frame, profileID: profile)
            : blank ? store.addBlankWindow(frame: frame, profileID: profile)
            : store.addWindow(spaceID: store.focusedSpaceID(window: store.lastNormalWindowID), frame: frame)
    }

    /// A window just added to the store: the engine makes it.
    func open(_ window: UUID, from source: Shell) {
        coming.append(window)
        order("newWindow", in: source.window)
    }

    /// In front, opened again when it was closed.
    func bring(_ window: UUID, from source: Shell) {
        if windows[window] != nil { return order("activateWindow", in: window) }
        guard !coming.contains(window) else { return }
        coming.append(window)
        order("newWindow", in: source.window)
    }

    /// AppDelegate.mainWindowWillClose: the last normal window is only hidden.
    func closed(_ window: UUID) {
        guard let shell = windows[window] else { return }
        shell.answer(nil)
        if shell.little != nil {
            shell.archiveLittle()
            windows[window] = nil
            told[window] = nil
            return
        }
        shell.within { shell.closeTheme() }
        shell.closeBoost()
        windows[window] = nil
        MediaScanner.shared.forget(window)
        told[window] = nil
        holders = holders.filter { $0.value != window }
        if store.isStandalone(window: window) || browsers.keys.contains(where: { !store.isStandalone(window: $0) }) { store.removeWindow(window) }
        if !browsers.keys.contains(where: { store.window($0).isIncognito }) { incognitoDownloads = DesktopDownloads() }
        if windows[store.activeWindowID] == nil, let next = browsers.keys.first { store.activeWindowID = next }
    }

    /// Gives each tab on screen's page to one window (PageElsewhere); the others show its picture.
    private func settle() {
        let shown = store.prefs.windows.compactMap { w in
            windows[w.id].map { _ in (w.id, Set(store.selectedTabID(in: store.focusedSpaceID(window: w.id), window: w.id).map(store.paneTabIDs) ?? [])) }
        }
        for tab in shown.reduce(into: Set<UUID>(), { $0.formUnion($1.1) }) {
            let all = shown.map { PageElsewhere.Window(id: $0.0, shows: $0.1.contains(tab), holdsPage: holders[tab] == $0.0) }
            let active = store.activeWindowID, showing = all.filter(\.shows)
            let next = showing.first { $0.id == active } ?? showing.first { !PageElsewhere.blurs(in: $0.id, windows: all, activeWindow: active) }
            if let next { holders[tab] = next.id }
        }
    }

    // MARK: Telling

    /// Tells each window's state when it differs from its last, and watches what they read: the next change to any of it
    /// tells again, once per turn of the loop.
    func publish() {
        watch += 1
        let mine = watch
        var asks: [DesktopPictureInPicture.Ask] = []
        let states = withObservationTracking {
            settle()
            settleEasels()
            settleMedia()
            settleDownloadPictures()
            settlePlayer()
            asks = pictureAsks()
            let active = store.activeWindowID
            return windows.map { id, shell in
                (id, shell.within {
                    if shell.little == nil {
                        shell.settlePeeks()
                        shell.settlePicks()
                        shell.settleHome(active: id == active)
                        if let tab = store.selectedTabID(in: store.focusedSpaceID(window: id), window: id) { shown.formUnion([tab] + store.paneTabIDs(for: tab)) }
                        shell.settleFloating()
                        shell.settleSync()
                        shell.settleDeveloper()
                        shell.settleContainers(active: id == active)
                        shell.settleMedia()
                        shell.settleUpdate(active: id == active)
                    }
                    shell.settleToolbar()
                    return shell.state
                })
            }
        } onChange: {
            Task { @MainActor [weak self] in
                if let self, self.watch == mine { self.publish() }
            }
        }
        for (id, state) in states {
            // Asked for, they are told though nothing else changed.
            let wantsTexts = windows[id]?.wantsTexts == true
            guard let data = try? encoder.encode(state), data != told[id] || wantsTexts else { continue }
            told[id] = data
            guard wantsTexts else { tell(id, String(decoding: data, as: UTF8.self)); continue }
            // With this one only: they are long, and the interface keeps them.
            windows[id]?.wantsTexts = false
            var whole = state
            whole.texts = L10n.catalog.texts
            if let data = try? encoder.encode(whole) { tell(id, String(decoding: data, as: UTF8.self)) }
        }
        asks.forEach(run)
    }

    /// `telling`: false for a call that nearly always changes nothing; what it does change is told by the watch.
    /// Runs one of the engine's calls in its window (null: the one in use), then tells what changed.
    static func enter<T>(_ window: UnsafePointer<CChar>?, or none: T, telling: Bool = true, _ body: @MainActor (Shell) -> T) -> T {
        guard let shared = running else { return none }
        let named = window.map { UUID(uuidString: String(cString: $0)) }
        guard let shell = named.map({ $0.flatMap { shared.windows[$0] } }) ?? shared.current else { return none }
        let before = shared.store.activeWindowID
        let result = shell.within { body(shell) }
        // A page incognito can't show went to a normal window (createTab).
        let active = shared.store.activeWindowID
        if active != before, active != shell.window { shared.bring(active, from: shell) }
        if let activated = shared.activated { shared.store.activeWindowID = activated }
        shared.activated = nil
        if telling { shared.publish() }
        return result
    }

    func stop() {
        LiveFolderManager.shared.stop()
        PageWatchService.shared.stop()
        for shell in windows.values {
            shell.archiveLittle()
            shell.within { shell.closeTheme() }
        }
        store.flushSaves()
        flushEasels()
        bindings.flushSaves()
        sync.flushSaves()
        let install = updates.leaves()
        waitForPersistenceWrites()
        install?()
    }
}
