import CraCore
import Foundation

/// A Little Window (LittleWindowController): a window with one page, in no space until it is sent to one. The store never
/// hears of it; its commands act on the page, and the rest on the browser window in use last.
struct LittleState: Encodable {
    /// Its page; none in the card, and once it has gone to a tab.
    var id: UUID?
    var url: String
    /// Only the command bar.
    var card: Bool
    var host: String?
    var insecure: Bool
    /// The "Open in" button: the space, its keys, and whether there is a menu of others.
    var space: String
    var keys: String?
    var chevron: Bool
    var tones: DesktopLittle.Tones
    var menu: [DesktopLittle.SpaceRow]?
    /// None: no puzzle piece.
    var extensions: [DesktopExtensions.Tile]
    var extensionsOpen: Bool
    var download: DownloadsState.Row?
    /// The keys in the buttons' tips.
    var backKeys: String?
    var copyKeys: String?
    /// Its strip hides until it is needed.
    var floats: Bool?
    /// The page's profile, once there is one besides Default, and all of them for its menu (LittleWindowController.showsProfile).
    var profile: String?
    var profiles: [Profile]?
    struct Profile: Encodable {
        /// None: Default.
        var id: UUID?
        var name: String
        var on: Bool
    }
}

extension Shell {
    /// AppDelegate.refreshTarget: the space "Open in" names.
    var littleTarget: UUID {
        let picked = little?.target.space(lastUsed: store.focusedSpaceID(window: store.lastNormalWindowID))
        return picked.flatMap { store.space($0) == nil || store.isStandalone(space: $0) ? nil : $0 } ?? store.focusedSpaceID(window: store.lastNormalWindowID)
    }

    var littleState: LittleState? {
        guard let little, let space = store.space(littleTarget) else { return nil }
        let url = littlePage?.url ?? ""
        let live = little.download.shown.flatMap { id in downloads.live.first { $0.id == id } }
        return LittleState(id: littlePage?.id, url: url, card: little.isCard, host: LittleAddress.host(of: url), insecure: LittleAddress.isInsecure(url),
                           space: space.title, keys: shortcut("promoteLittleWindow")?.display, chevron: LittleMoveMenu.showsChevron(spaces: store.spaceOrder.count),
                           tones: little.tones(space: space.theme),
                           menu: little.menuOpen ? DesktopLittle.rows(store.orderedSpaces, target: space.id, dark: shownDark) : nil,
                           extensions: extensions.tiles, extensionsOpen: little.extensionsOpen,
                           download: live.map { downloadRow(.live($0), now: Date()) },
                           backKeys: shortcut("goBack")?.display, copyKeys: shortcut("copyURL")?.display, floats: floatsKind == .little ? true : nil,
                           profile: store.profiles.isEmpty ? nil : store.profileName(littleProfile),
                           profiles: store.profiles.isEmpty ? nil : profileRows.map { .init(id: $0.id, name: $0.name, on: $0.id == littleProfile) })
    }

    /// The pages it keeps: its own, and those on their way to another window.
    var littlePages: [PeekPage] { (littlePage.map { [$0] } ?? []) + littleLeaving }

    // MARK: Commands

    func run(little command: ShellCommand) -> Bool? {
        guard let little else { return nil }
        switch command.do {
        case .pageChanged where command.id == littlePage?.id:
            guard let id = command.id else { return false }
            if let secure = command.on, let cert = command.x, let content = command.y {
                connections[id] = .init(secureConnection: secure, certStatus: UInt(cert), contentStatus: UInt(content))
            }
            if let url = command.url, !url.isEmpty { littlePage?.url = url }
            if let title = command.title { littleTitle = title }
        case .pageNav where command.id == littlePage?.id:
            guard let id = command.id else { return false }
            pageNavs[id] = PageNav(back: command.back == true, forward: command.forward == true, loading: command.on == true, colour: command.colour).after(pageNavs[id])
        // It closed itself.
        case .closeTab where command.id == littlePage?.id: leaveLittle()
        case .pageChanged, .pageNav, .closeTab, .pageAudible, .pageCapturing, .selectTab, .paneArea, .systemDark, .openBar, .windowMade: break
        case .pointer: lookAtToolbar(command)
        case .barArea: return barArea(command)
        case .windowFrame:
            guard let x = command.x, let y = command.y, let width = command.width, let height = command.height else { return false }
            let now = CGRect(x: x, y: y, width: width, height: height), before = frame
            frame = now
            if let s = command.screen, s.count == 4 { screen = CGRect(x: s[0], y: s[1], width: s[2], height: s[3]) }
            // Only a size the person gave it is kept, not the one it was made with, nor one Sway's companion gave it.
            if !little.isCard, !Shared.onSway, let before, before.size != now.size, now.size != littleMade { store.prefs.littleWindowSize = DesktopLittle.saved(now.size) }
        case .activateWindow: self.little?.became(key: true, at: Date())
        case .pointerAway:
            self.little?.became(key: false, at: Date())
            self.little?.closeMenus()
            if little.isCard, littleSeen { dismissCard() }
        case .little:
            switch command.title {
            case "open": promote(to: nil)
            case "openIn":
                guard let space = command.url.flatMap(UUID.init), store.space(space) != nil else { return false }
                promote(to: space)
            case "menu": perform("littleWindowOpenInMenu")
            case "profile":
                let id = command.url.flatMap(UUID.init)
                guard littlePage != nil, id == nil ? command.url == nil : store.profile(id) != nil else { return false }
                changeProfile(to: id)
            case "closeMenus": self.little?.closeMenus()
            case "extensions":
                commandBar.close()
                self.little?.menuOpen = false
                self.little?.extensionsOpen.toggle()
            case "goBack", "copyURL", "editURL": perform(command.title ?? "")
            case "close": closeLittle()
            // Two fingers across its strip go back or forward, as over its page: `x` and `y` as the content moves.
            case "swipeBegan": littleSwipe.begin()
            case "swipe":
                guard let x = command.x, let y = command.y else { return false }
                _ = littleSwipe.move(dx: x, dy: y, inverted: true)
            case "swipeEnded":
                guard let page = littlePage, let way = littleSwipe.end() else { break }
                if way == .forward { order("goForward", id: page.id) } else if pageNavs[page.id]?.back == true { order("goBack", id: page.id) }
            default: return false
            }
        case .extensionAct:
            self.little?.extensionsOpen = false
            return nil
        default: return nil
        }
        if command.do == .activateWindow { littleSeen = true }
        return true
    }

    /// LittleWindowController.handle(action:): whether the command was this window's.
    func perform(little id: String) -> Bool {
        guard let little, !little.leaving else { return true }
        switch id {
        case "closeTab", "closeWindow":
            if little.isCard { dismissCard() } else if id == "closeTab", commandBar.isOpen { commandBar.close() } else { closeLittle() }
        case "newTab", "editURL": openLittleBar()
        case "goBack":
            guard let page = littlePage else { break }
            if LittleWindowBack.step(pageCanGoBack: pageNavs[page.id]?.back == true, hasPage: true, peek: false, by: .command) == .history { order("goBack", id: page.id) }
        case "copyURL":
            guard let page = littlePage else { break }
            order("copy", text: CleanURL.withoutTrackers(page.url))
            toast(L10n.tr("Copied Current URL"))
        case "copyURLMarkdown":
            guard let page = littlePage else { break }
            order("copy", text: CleanURL.markdown(title: littleTitle, url: page.url))
            toast(L10n.tr("Copied URL as Markdown"))
        case "copyURLQuote": if let page = littlePage { copyQuote(from: page.id, url: page.url) }
        case "pasteAndGo", "stayOnTop": return perform(more: id, current: nil)
        case "clearCache", "clearCookies", "clearSiteData":
            if let page = littlePage { order("clearData", id: page.id, text: id == "clearCache" ? "cache" : id == "clearCookies" ? "cookies" : "siteData") }
        case "pictureInPicture": if let page = littlePage { shared.togglePicture(page.id) }
        case _ where Self.engineCommands.contains(id): if let page = littlePage { order(id, id: page.id) }
        case "promoteLittleWindow": promote(to: nil)
        case "littleWindowOpenInMenu":
            guard littlePage != nil, LittleMoveMenu.showsChevron(spaces: store.spaceOrder.count) else { break }
            commandBar.close()
            self.little?.extensionsOpen = false
            self.little?.menuOpen.toggle()
        case _ where id.hasPrefix("moveTabToSpace"):
            if let n = Int(id.dropFirst(14)), store.spaceOrder.indices.contains(n - 1) { promote(to: store.spaceOrder[n - 1]) }
        // A Little Window has no sidebar and no split.
        case "toggleSidebar", "pinTab", "favoriteTab", "renameTab", "duplicateTab", OpenTabInLittleWindow.action, "resetTab", "muteTab", "unloadTab", "clearToday", "resetSpaceTabs",
             "nextTab", "previousTab", "recentTab", "recentTabBackward", "recentTabAllSpaces", "recentTabAllSpacesBackward", "revealTab", "collapsePinned",
             "collapseAllFolders", "expandAllFolders", "openExtensions", "newProfile", "changeProfile": break
        case _ where Self.splitCommands.contains(id) || id.hasPrefix("splitPane"): break
        case "newWindow", "newIncognitoWindow", "newBlankWindow", "newLittleWindow", "closeLittleWindows", "appearanceAutomatic", "appearanceLight", "appearanceDark", "toggleDarkWebsites", "toggleDarkWebsiteForSite":
            return false
        default: shared.perform(id, inBrowserFrom: self)
        }
        return true
    }

    // MARK: Its bar

    /// LittleWindowController.openCommandBar.
    func openLittleBar() {
        guard let little else { return }
        self.little?.closeMenus()
        commandBar.theme = store.focusedSpace.theme.resolved(systemDark: little.isCard || shownDark)
        commandBar.focusedSpaceID = store.focusedSpaceID
        commandBar.spaceShown = littleTarget
        commandBar.window = .littleWindow
        commandBar.open(mode: littlePage == nil ? .newTab : .editURL, prefill: littlePage.map { ChromePageAddress.display($0.url) })
    }

    /// The card is its bar: with that gone it goes, unless the row opened a page.
    func littleBarClosed() {
        Task { @MainActor [weak self] in
            if let self, self.little?.isCard == true, !self.commandBar.isOpen { self.dismissCard() }
        }
    }

    /// LittleWindowController.handleCommit.
    func commit(little s: Suggestion?, typed: String) {
        let query = commandBar.query, search = commandBar.engine.searchURL
        func open(_ url: String, address: Bool = false) {
            store.recordQuerySelection(query: query, url: url)
            if address { store.recordTyped(url: url, profile: store.profileID(space: littleTarget)) }
            loadLittle(url)
        }
        guard let s else {
            if typed.isEmpty { return }
            let address = store.isAddress(typed, profile: store.profileID(space: littleTarget))
            return open(address ? SuggestionEngine.urlFromInput(typed) : search(typed), address: address)
        }
        switch s.kind {
        case .switchToTab(let id):
            store.recordQuerySelection(query: query, url: s.url ?? "")
            store.selectTab(id)
            shared.bring(store.activeWindowID, from: self)
        case .archived(let id):
            store.restoreArchived(id)
            shared.bring(store.activeWindowID, from: self)
        case .navigate:
            let address = TypedURL.navigation(typed: typed, rowURL: s.url, rowIsForTyped: typed == query,
                                              typedHosts: store.typedHosts(profile: store.profileID(space: littleTarget)))
            open(address ?? search(typed), address: address != nil)
        case .search: open(s.url ?? search(typed))
        case .history, .topDomain: open(s.url ?? "", address: true)
        case .command(let id): perform(id)
        case .switchSpace(let id):
            little?.target.pick(id)
            if little?.isCard == true { openLittleBar() }
        case .moveToSpace(let id): promote(to: id)
        case .moveToFolder, .revealFolder: break
        }
    }

    static let skipsProfileWarningKey = "shouldBypassConfirmLittleWindowProfileDialog"

    /// LittleWindowController.changeProfile: asks once, then the page loads again in the other one, which its site keeps.
    private func changeProfile(to id: UUID?) {
        guard id != littleProfile else { return }
        if UserDefaults.standard.bool(forKey: Self.skipsProfileWarningKey) { return reload(inProfile: id) }
        ask(.littleProfile(store.profileName(id))) { [weak self] n, _ in
            guard n == 0, let self else { return }
            if self.dialogSuppressed { UserDefaults.standard.set(true, forKey: Self.skipsProfileWarningKey) }
            self.reload(inProfile: id)
        }
    }

    private func reload(inProfile id: UUID?) {
        guard let page = littlePage else { return }
        let address = LittleProfileChange.address(opened: littleOpened, shown: page.url, wentOn: pageNavs[page.id]?.back == true)
        littleProfile = id
        store.prefs.siteProfiles.remember(id, for: address)
        // The engine sees it is another profile's, and loads it again there.
        littlePage = PeekPage(id: page.id, url: address, profile: shared.folder(ofProfile: id))
        pageNavs[page.id] = nil
    }

    func loadLittle(_ url: String) {
        littleOpened = url
        if let page = littlePage {
            littlePage?.url = url
            return order("navigate", id: page.id, text: url)
        }
        guard little?.leaving == false else { return }
        littleProfile = store.profileID(space: littleTarget)
        littlePage = PeekPage(id: UUID(), url: url, profile: shared.folder(ofProfile: littleProfile))
        let size = DesktopLittle.size(saved: store.prefs.littleWindowSize)
        guard let card = frame, let room = screen, let place = little?.expand(from: card, to: size, screen: room) else {
            _ = little?.expand(from: .zero, to: size, screen: CGRect(origin: .zero, size: size))
            return putLittle(CGRect(origin: frame?.origin ?? .zero, size: size))
        }
        putLittle(place)
    }

    private func putLittle(_ place: CGRect) {
        littleMade = place.size
        order("placeWindow", text: [place.minX, place.minY, place.width, place.height].map { String(Int($0.rounded())) }.joined(separator: " "))
    }

    // MARK: Going

    /// LittleWindowController.dismissCard: it fades and closes.
    func dismissCard() {
        guard little?.isCard == true, little?.leave() == true else { return }
        order("fadeWindow", n: Int((LittleCard.fadeDuration * 1000).rounded()))
    }

    func closeLittle() { order("closeWindow") }

    private func leaveLittle() {
        littlePage = nil
        if little?.leave() == true { closeLittle() }
    }

    /// Its page, for the archive, as the window goes; nil when there is nothing to keep.
    func archiveLittle() {
        guard let page = littlePage, little?.promoted == false else { return }
        store.archiveLittleWindowPage(url: page.url, title: littleTitle, profile: littleProfile)
        littlePage = nil
    }

    /// LittleWindowController.promote(to:): its page, live as it is, a Today tab of `wanted` or of the space "Open in" names.
    func promote(to wanted: UUID?) {
        guard let page = littlePage, little?.leaving == false else { return }
        commandBar.close()
        let space = wanted.flatMap { store.space($0) != nil && !store.isIncognito(space: $0) ? $0 : nil } ?? littleTarget
        let window = shared.browserWindow(for: space)
        store.activeWindowID = window
        let tab = store.createTab(url: page.url, title: littleTitle, in: space, select: true, window: window).id
        (pageNavs[tab], connections[tab]) = (pageNavs[page.id], connections[page.id])
        shared.holders[tab] = window
        little?.promote()
        _ = little?.leave()
        littlePage = nil
        littleLeaving.append(PeekPage(id: tab, url: page.url, profile: page.profile))
        order("rename", id: page.id, text: tab.uuidString)
        // Not before the other window has it.
        order("closeWindowOnceGiven")
        shared.bring(window, from: self)
    }

    // MARK: Links

    /// A page's link opens elsewhere than its own tab, or as a plain click does (`asked` .link). True: Cra opened it.
    func openLink(_ url: String, asked: DesktopLittle.Asked, from id: UUID, held: Int, age: TimeInterval, opener: Bool) -> Bool {
        let settings = store.settings
        let outcome: WindowLinkClick.Outcome?
        if littlePage?.id == id {
            outcome = DesktopLittle.link(url, asked, held: held, age: age, in: .littleWindow, settings: settings, keepsOpener: opener)
        } else if peeks[id] != nil {
            outcome = DesktopLittle.link(url, asked, held: held, age: age, in: .peek, settings: settings, incognito: incognito, keepsOpener: opener)
        } else {
            guard let tab = store.item(id)?.tab else { return false }
            outcome = DesktopLittle.tabLink(url, asked, held: held, age: age, settings: settings, incognito: incognito)
            // A Shift-click, or another site's link, may open in a Peek.
            if outcome == nil {
                if DesktopLittle.middleClickAddsPane(url, asked, held: held, age: age, panes: store.paneTabIDs(for: id).count, limit: store.splitPaneLimit, settings: settings) {
                    return openInSplit(url: url, from: id)
                }
                // BrowserManager.opensTabInGroup.
                if asked == .window, let slot = store.groupLinkClickSlot(url, from: id, clickModifiers: DesktopLittle.modifiers(held: held), clickAge: age) {
                    openBehind(url, from: id, in: slot)
                    return true
                }
                guard asked != .behind, asked != .split, asked != .download,
                      DesktopPeeks.opens(url, from: tab.url, shiftClick: asked == .window, newTab: asked == .newTab, held: held, age: age,
                                         fromPinned: store.isPinned(id), settings: settings) else { return false }
                // Its page is made already, and answers the one that asked: it goes in the Peek itself (adoptPage).
                if opener, asked == .newTab {
                    pageTurn.peeksPopup = id
                    return false
                }
                openPeek(url, from: id)
                return true
            }
        }
        switch outcome {
        case .loadsHere: loadLittle(url)
        case .newWindow: shared.newWindow(incognito: incognito, from: self, url: url)
        case .littleWindow: shared.openLittle(url, from: self, tab: id)
        case .splitWithTab:
            guard let peek = peeks[id] else { return openInSplit(url: url, from: id) }
            joinSplit(peek, with: url)
        case nil: return false
        }
        return true
    }
}

extension Shared {
    /// What a Little Window starts with, until the engine has made its window.
    struct LittleStart { var little: DesktopLittle; var page: PeekPage?; var place: CGRect; var profile: UUID? }

    var littles: [Shell] { windows.values.filter { $0.little != nil } }

    /// Whether desktop/linux/sway's companion places the windows.
    fileprivate static var onSway: Bool {
        #if os(Linux)
        DesktopLittle.swayCompanionLock(environment: ProcessInfo.processInfo.environment).map { FileManager.default.fileExists(atPath: $0) } == true
        #else
        false
        #endif
    }

    /// The folder a profile's pages load in; nil: Default's.
    func folder(ofProfile id: UUID?) -> String? { store.profilePath(profile: id).map { URL(fileURLWithPath: $0).lastPathComponent } }

    /// AppDelegate.openLittleWindow: with no address, the card. `tab`: the page the link was in, whose profile it keeps.
    func openLittle(_ url: String?, space: UUID? = nil, page: UUID = UUID(), from source: Shell, tab: UUID? = nil) {
        let id = UUID(), lastUsed = store.focusedSpaceID(window: store.lastNormalWindowID)
        // A site whose profile was picked in one opens in a space of that profile.
        let space = space ?? (tab == nil ? url.flatMap { store.prefs.siteProfiles.space(for: $0, lastUsed: lastUsed, in: store.orderedSpaces) } : nil)
        let profile = tab.flatMap { tab in
            tab == source.littlePage?.id ? .some(source.littleProfile) : source.store.item(source.peeks[tab]?.source ?? tab).map { store.profileID(item: $0.id) }
        } ?? store.profileID(space: space ?? lastUsed)
        let little = DesktopLittle(space: space.flatMap { store.space($0) == nil || store.isIncognito(space: $0) ? nil : $0 }, card: url == nil,
                                   dark: systemDark, now: Date())
        let room = source.screen ?? windows.values.compactMap(\.screen).first ?? CGRect(origin: .zero, size: DesktopLittle.defaultSize)
        let place = little.place(size: DesktopLittle.size(saved: store.prefs.littleWindowSize), screen: room, others: littles.count, onSway: Self.onSway)
        littlesComing[id] = LittleStart(little: little, page: url.map { PeekPage(id: page, url: $0, profile: folder(ofProfile: profile)) }, place: place, profile: profile)
        ask(for: id, in: source.window)
        watchLittles()
    }

    /// Every minute while there is one: those left alone go to the archive.
    private func watchLittles() {
        guard !littlesWatched else { return }
        littlesWatched = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(60))
            guard let self else { return }
            self.littlesWatched = false
            let rule = self.store.settings.littleWindowArchiveAfter
            for shell in self.littles where shell.little?.expired(rule, now: Date()) == true { shell.closeLittle() }
            if !self.littles.isEmpty || !self.littlesComing.isEmpty { self.watchLittles() }
        }
    }

    /// The browser window for `space` (SpaceWindow): one that shows it, else the one in use last.
    func browserWindow(for space: UUID) -> UUID {
        let open = store.prefs.windows.filter { windows[$0.id] != nil && !store.isStandalone(window: $0.id) }
        return SpaceWindow.window(for: space, windows: open.map { ($0.id, store.focusedSpaceID(window: $0.id)) }, lastUsed: store.lastNormalWindowID)
    }

    /// A command of the app's, given in a Little Window: the browser window used last runs it, in front.
    func perform(_ id: String, inBrowserFrom source: Shell) {
        let window = store.lastNormalWindowID
        if let shell = windows[window] { shell.within { shell.perform(id) } }
        bring(window, from: source)
    }

    /// AppDelegate.openExternalURL: a link another program opened with Cra.
    func openOutside(_ url: String, from source: Shell) {
        switch store.settings.destination(forExternalURL: url) {
        case .littleWindow(let space): return openLittle(url, space: space, from: source)
        case .space(let id) where store.space(id) != nil:
            let window = browserWindow(for: id)
            store.activeWindowID = window
            store.createTab(url: url, in: id, select: true, window: window, fresh: true)
            bring(window, from: source)
        case .space, .mostRecentSpace:
            let window = store.lastNormalWindowID
            store.activeWindowID = window
            store.createTab(url: url, select: true, window: window, fresh: true)
            bring(window, from: source)
        }
        // Started on a new tab by this link: its page is what the window shows.
        if store.settings.startOnNewTab, let shell = windows[store.activeWindowID], shell.commandBar.isOpen { shell.commandBar.close() }
    }
}
