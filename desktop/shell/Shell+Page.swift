import CraCore
import Foundation

/// What a window has over its pages, and asks them.
struct PageTurn: Equatable {
    var link = DesktopLink()
    var find: DesktopFind?
    /// The last words searched here, which the bar opens with.
    var searched = ""
    var history: PageExtras.History?
    /// Which side's menu the page's history was asked for.
    /// The pinned tab whose pop-up, on its way, goes in a Peek.
    var peeksPopup: UUID?
    var historyAsked: (page: UUID, forward: Bool, newTab: Bool)?
    var histories = 0
    /// Ctrl+F waits for the page's selection.
    var finds = 0

    static func == (a: PageTurn, b: PageTurn) -> Bool {
        (a.link, a.find, a.searched, a.history, a.histories, a.finds) == (b.link, b.find, b.searched, b.history, b.histories, b.finds)
            && a.historyAsked?.page == b.historyAsked?.page && a.historyAsked?.forward == b.historyAsked?.forward
    }
}

struct PageExtras: Encodable {
    /// The link under the pointer, over the page it is in.
    struct Link: Encodable { var page: UUID; var address, lead, emphasis, trail, fill: String }
    struct Find: Encodable { var page: UUID; var query: String; var matches: String?; var none: Bool?; var focus: Int }
    struct Popups: Encodable {
        struct Row: Encodable { var n: Int; var title, url: String }
        var page: UUID
        var title, heading: String
        var rows: [Row]
        var all, allow: String?
        var allowed: Bool?
    }
    /// Back's or Forward's menu: `n` is new each time.
    struct History: Encodable, Equatable {
        struct Row: Encodable, Equatable { var n: Int; var title, url: String }
        var n: Int
        var page: UUID
        var forward: Bool
        var rows: [Row]
        var fill, hover, ink: String
    }
    /// The buttons of the Reader over a page (Shell+Reader.swift), and its Aa menu.
    struct Reader: Encodable { var page: UUID; var close: String; var look: DesktopReader.Look }
    var link: Link?
    var find: Find?
    /// Of each page on screen that has some.
    var popups: [Popups]?
    var history: History?
    /// The sheet over each page that asks something.
    struct Ask: Encodable { var page: UUID; var n: Int; var dialog: DesktopDialog.Look }
    var asks: [Ask]?
    /// CrashedPageView: a page whose process ended by itself, and its words around the link that loads it again.
    struct Crash: Encodable { var page: UUID; var before, link, after, code: String }
    var crashes: [Crash]?
    /// The address shown is of a page anyone on the way can read (DeveloperBarAddress).
    var insecure: Bool?
    /// It has the whole screen: only what Cra says shows over it.
    var full: Bool?
    var readers: [Reader]?
    /// The address field's Reader button, which is there: whether Reader is open.
    var reader: Bool?
}

extension Shell {
    static let findCommands: Set<String> = ["find", "findNext", "findPrevious", "useSelectionForFind", "jumpToSelection"]

    var pageExtras: PageExtras? {
        let panes = little != nil ? [littlePage?.id].compactMap { $0 } : store.selectedTabID.map(store.paneTabIDs) ?? [], shown = panes + [shownPeek?.id].compactMap { $0 }
        let popups = shown.compactMap(popupsState)
        let find = pageTurn.find.flatMap { f -> PageExtras.Find? in
            guard f.page == shownPage else { return nil }
            var matches: String?
            if case .matches(let text) = f.trailing { matches = text }
            return .init(page: f.page, query: f.query, matches: matches, none: f.trailing == .notFound ? true : nil, focus: f.focus)
        }
        let extras = PageExtras(link: linkState(shown), find: find, popups: popups.isEmpty ? nil : popups, history: pageTurn.history.flatMap { shown.contains($0.page) ? $0 : nil },
                                asks: asksState(shown), crashes: crashesState(shown), insecure: DeveloperBarAddress.glyph(url: shownURL) == .insecure ? true : nil,
                                full: shownPage.flatMap { shared.taken[$0]?.hasScreen } == true ? true : nil, readers: readersState, reader: readerButton)
        return extras.link == nil && extras.find == nil && extras.popups == nil && extras.history == nil && extras.asks == nil && extras.crashes == nil && extras.insecure == nil && extras.full == nil && extras.readers == nil && extras.reader == nil ? nil : extras
    }

    private func linkState(_ shown: [UUID]) -> PageExtras.Link? {
        let link = pageTurn.link
        guard let page = link.page, shown.contains(page) else { return nil }
        let surface: LinkPreview.Surface = little != nil ? .littleWindow : peeks[page] != nil ? .peek : .tab
        let grouped = little == nil && store.item(page) != nil && store.groupLinkClickSlot(link.address, from: page, clickModifiers: DesktopLittle.modifiers(held: 6), clickAge: 0) != nil
        let text = link.text(surface: surface, inGroup: grouped, incognito: incognito, settings: store.settings)
        let theme = little != nil ? (store.space(littleTarget) ?? store.focusedSpace).theme : store.focusedSpace.theme
        let fill = LinkPreview.fill(themeColor: theme.resolved(systemDark: shownDark).paletteSource)
        return .init(page: page, address: link.address, lead: text.lead, emphasis: text.emphasis, trail: text.trail,
                     fill: Self.css(fill))
    }

    private func crashesState(_ shown: [UUID]) -> [PageExtras.Crash]? {
        let line = CrashedPage.line
        let crashes = shown.compactMap { page in shared.crashed[page].map { PageExtras.Crash(page: page, before: line.before, link: line.link, after: line.after, code: CrashedPage.codeText($0)) } }
        return crashes.isEmpty ? nil : crashes
    }

    private static func css(_ c: RGB) -> String { "rgb(\([c.r, c.g, c.b].map { String(Int(($0 * 255).rounded())) }.joined(separator: " ")))" }

    private func popupsState(_ page: UUID) -> PageExtras.Popups? {
        // A Little Window has no tabs to open them in.
        guard little == nil, let waiting = shared.popups[page]?.waiting, !waiting.isEmpty else { return nil }
        let url = peeks[page]?.url ?? store.item(page)?.tab?.url ?? ""
        return .init(page: page, title: BlockedPopups.buttonTitle(count: waiting.count), heading: BlockedPopups.heading(count: waiting.count),
                     rows: waiting.map { .init(n: $0.id, title: BlockedPopups.menuTitle(url: $0.url), url: $0.url) },
                     all: waiting.count > 1 ? BlockedPopups.openAllTitle(count: waiting.count) : nil, allow: BlockedPopups.allowTitle(pageURL: url),
                     allowed: shared.popupsAllowed.contains(page) ? true : nil)
    }

    /// Whether Back does something: a tab a link opened closes to where it came from.
    func goesBack(_ page: UUID?, _ nav: PageNav) -> Bool {
        guard !nav.back, little == nil, let page, store.item(page)?.isTab == true else { return nav.back }
        return store.backStep(page, canGoBack: false) != .none
    }

    // MARK: Commands

    /// What pages say, and what is done over them; nil for another command. A page's address and load are only looked at.
    func run(page command: ShellCommand) -> Bool? {
        switch command.do {
        case .pageChanged:
            if let id = command.id, id == pageTurn.find?.page, let url = command.url, !url.isEmpty, pageTurn.find?.moved(to: url) == true { closeFind() }
            return nil
        case .pageNav:
            if let id = command.id, id == pageTurn.find?.page, pageTurn.find?.loading(command.on == true) == true { search(forward: true) }
            return nil
        // Its keys go up in another window.
        case .deactivateWindow:
            pageTurn.link.holds(0)
            return nil
        case .pageAnswered:
            guard let id = command.id, let on = command.on, let answer = shared.leaves.answered(id, leaves: on) else { return false }
            switch answer {
            case .closes(let what, let window): (shared.windows[window] ?? self).leave(what)
            case .stays(let what, let window): (shared.windows[window] ?? self).stay(what)
            }
        case .lastCloses: quit()
        // `text`: how its process ended, nothing once it has one again; `n`: the error code.
        case .pageEnded:
            guard let id = command.id else { return false }
            shared.crashed[id] = CrashedPage.shows(ended: command.text ?? "") ? command.n ?? 0 : nil
            if command.text?.isEmpty == false { shared.taken[id] = nil }
        case .pagePopups:
            guard let id = command.id, let told = command.text.flatMap({ try? JSONDecoder().decode(PopupList.self, from: Data($0.utf8)) }) else { return false }
            var list = shared.popups[id] ?? BlockedPopups()
            list.update(ids: told.ids, urls: told.urls)
            shared.popups[id] = list.listed.isEmpty ? nil : list
            if command.on == true { shared.popupsAllowed.insert(id) } else { shared.popupsAllowed.remove(id) }
        case .linkHover:
            guard let id = command.id else { return false }
            pageTurn.link.hovers(command.url ?? "", on: id)
        case .findFound:
            guard let id = command.id, id == pageTurn.find?.page, let n = command.n else { return false }
            pageTurn.find?.found(n, active: Int(command.x ?? 0))
        case .pageZoomed:
            guard let level = command.x else { return false }
            toast(PageZoomSteps.label(level: level))
        case .pageHistory:
            guard let id = command.id, let json = command.text, let asked = pageTurn.historyAsked, asked.page == id else { return false }
            pageTurn.historyAsked = nil
            if asked.newTab {
                if let row = BackForwardMenu.newTabPage(history: json, direction: asked.forward ? .forward : .back) { openHistoryPage(row.url, row.title, from: id) }
                break
            }
            pageTurn.histories += 1
            let rows = BackForwardMenu.rows(history: json, direction: asked.forward ? .forward : .back)
            let tones = ArcMenuTones(theme: store.focusedSpace.theme.resolved(systemDark: shownDark), dark: shownDark)
            pageTurn.history = rows.isEmpty ? nil : .init(n: pageTurn.histories, page: id, forward: asked.forward, rows: rows.map { .init(n: $0.entryID, title: $0.title, url: $0.url) },
                                                          fill: Self.css(tones.fill), hover: Self.css(tones.hover), ink: Self.css(tones.ink))
        // `n`: ExclusiveAccessNotice; `x`: the window was full screen before.
        case .pageTook:
            guard let id = command.id, let n = command.n else { return false }
            var taken = shared.taken[id] ?? DesktopPageTaken()
            let says = taken.takes(n, force: command.on == true, windowWasFull: command.x == 1, little: little != nil)
            shared.taken[id] = taken.isNothing ? nil : taken
            if command.x == 1, taken.hasScreen { shared.watchScreen(of: id) }
            if let says { toast(says) }
        // True: it was the press that leaves; else the page has it.
        case .fullscreenEscape:
            guard let id = shownPage, let outcome = shared.taken[id]?.pressesEscape(at: ProcessInfo.processInfo.systemUptime, offerTime: Self.toastTime) else { return false }
            guard outcome == .exitFullscreen else {
                toast(DesktopPageTaken.again)
                return false
            }
            order("exitFullscreen", id: id)
        // ChromiumHistorySwipe: two fingers back on a page with nothing behind it; `on`: they went all the way. True: Cra closes it.
        case .swipesBack:
            guard let id = command.id, let close = swipeBackClose(id) else { return false }
            if command.on == true { close() }
        case .appAsked: return askForApp(command)
        case .page: return act(overPage: command)
        case .openLinkInLittle:
            guard let url = command.url, !url.isEmpty else { return false }
            shared.openLittle(url, from: self)
        default: return nil
        }
        return true
    }

    private struct PopupList: Decodable { var ids: [Int]; var urls: [String] }

    /// The interface's `title`, about the page `id` or the one shown.
    private func act(overPage command: ShellCommand) -> Bool {
        guard let page = command.id ?? shownPage else { return false }
        switch command.title {
        case "find":
            guard let text = command.text, page == pageTurn.find?.page else { return false }
            if pageTurn.find?.types(text) == true { search(forward: true) }
        case "findNext", "findPrevious": search(forward: command.title == "findNext")
        case "findClose": closeFind()
        // `on`: Forward's.
        // historyTab: Ctrl was held on the button, and the nearest page opens in a new tab.
        case "history", "historyTab":
            pageTurn.historyAsked = (page, command.on == true, command.title == "historyTab")
            order("tellHistory", id: page)
        case "historyClosed": pageTurn.history = nil
        // `on`: Ctrl was held, its page opens in a new tab.
        case "goTo":
            guard let history = pageTurn.history, let row = history.rows.first(where: { $0.n == command.n }) else { return false }
            pageTurn.history = nil
            guard BackForwardMenu.pick(commandHeld: command.on == true) == .newTab else {
                order("goToEntry", id: history.page, n: row.n)
                break
            }
            openHistoryPage(row.url, row.title, from: history.page)
        // `n`: that one, else all.
        case "popup": openPopups(command.n, of: page)
        case "answer": return answer(page: page, command)
        case "crashReload":
            guard shared.crashed[page] != nil else { return false }
            order("reload", id: page)
        case "allowPopups": order("allowPopups", id: page, n: command.on == true ? 1 : 0)
        default: return false
        }
        return true
    }

    /// MainWindowController.openHistoryPage: in a new tab in front; the page stays where it is.
    private func openHistoryPage(_ url: String, _ title: String, from page: UUID) {
        let source = peeks[page]?.source ?? page
        if store.item(source) == nil { shared.newWindow(from: self, url: url) } else {
            store.createTab(url: url, title: title, in: store.spaceID(ofItem: source), select: true, referrer: source)
        }
    }

    // MARK: "Leave site?"

    /// Closes at once what has no page to ask, else once each has answered.
    func leave(_ what: DesktopPageLeaves.What, asking pages: [UUID]) {
        guard !pages.isEmpty else { return leave(what) }
        shared.leaves.ask(what, pages: pages, window: window)
        for page in pages { order("leavePage", id: page) }
    }

    private func leave(_ what: DesktopPageLeaves.What) {
        within {
            switch what {
            case .tab(let id, let commandW, let fromItsMenu): closeNow(id, commandW: commandW, fromItsMenu: fromItsMenu)
            case .archive(let id): store.archiveTab(id, reason: .manual)
            case .peek(let id): forget(id)
            case .back(let id, let referrer):
                store.item(referrer) == nil ? closeNow(id) : store.closeToReferrer(id, referrer: referrer, window: window)
            }
        }
    }

    private func stay(_ what: DesktopPageLeaves.What) {
        guard case .peek(let id) = what, let peek = peeks[id] else { return }
        peeks.comesBack(id)
        closedPeek = nil
        order("peekSource", id: id, text: peek.source.uuidString, n: 1)
    }

    func archive(_ id: UUID) { leave(.archive(id), asking: hasPage(id) ? [id] : []) }

    func hasPage(_ id: UUID) -> Bool { shared.pages[id] != nil }

    /// The closing Peek is out of sight: its page is asked behind it.
    func peekGone(_ id: UUID) {
        guard peeks.gone(id) else { return }
        leave(.peek(id), asking: hasPage(id) ? [id] : [])
    }

    /// What the swipe back closes: a tab a link opened, a Little Window (#495), and a Peek with its setting on (#2062).
    private func swipeBackClose(_ id: UUID) -> (() -> Void)? {
        let nav = pageNavs[id]?.back == true, peek = shownPeek?.id == id
        if peek || littlePage?.id == id {
            guard LittleWindowBack.step(pageCanGoBack: nav, hasPage: true, peek: peek, peekClosesOnBack: store.settings.peekClosesOnBack) == .close else { return nil }
            return peek ? { self.close(peek: id, by: .escape(prefersConfirmation: false)) } : { self.closeLittle() }
        }
        guard store.item(id)?.isTab == true, case .close = store.backStep(id, canGoBack: nav) else { return nil }
        return { self.goBack(id) }
    }

    /// Back on a tab with no page before.
    func goBack(_ id: UUID?) {
        guard let id, case .close(let referrer) = store.backStep(id, canGoBack: pageNavs[id]?.back == true) else { return order("goBack", id: id) }
        leave(.back(id, to: referrer), asking: hasPage(id) ? [id] : [])
    }

    // MARK: Find in page

    func perform(find id: String) {
        guard let page = shownPage else { return }
        guard let command = FindCommand(action: id) else { return order("showSelection", id: page) }
        let shown = pageTurn.find?.page == page
        switch command.effect(barShown: shown) {
        case .search(let forward): search(forward: forward)
        case .showBar, .searchSelection:
            pageTurn.finds += 1
            let mine = pageTurn.finds
            shared.ask(page, FindCommand.selectionScript) { [weak self] selection in
                guard let self, self.pageTurn.finds == mine else { return }
                self.pageTurn.finds += 1
                let query = command == .useSelection ? selection.trimmingCharacters(in: .whitespacesAndNewlines) : FindCommand.query(fromSelection: selection)
                if let query, !query.isEmpty { self.openFind(query, on: page) } else if command != .useSelection { self.openFind(nil, on: page) }
            }
            guard command != .useSelection else { break }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(FindCommand.selectionWait))
                guard let self, self.pageTurn.finds == mine else { return }
                self.pageTurn.finds += 1
                self.openFind(nil, on: page)
            }
        }
    }

    private func openFind(_ text: String?, on page: UUID) {
        guard page == shownPage else { return }
        let new = pageTurn.find?.page != page
        if new {
            if let old = pageTurn.find?.page { order("findStop", id: old) }
            let url = littlePage?.id == page ? littlePage?.url : peeks[page]?.url ?? store.item(page)?.tab?.url
            pageTurn.find = DesktopFind(page: page, address: url ?? "", query: text ?? pageTurn.searched)
        } else { pageTurn.find?.opens(text) }
        // A closed bar's words are found again from the first.
        if new || text != nil { search(forward: true) }
        order("focusInterface")
    }

    private func search(forward: Bool) {
        guard let find = pageTurn.find else { return }
        pageTurn.searched = find.query
        if find.query.isEmpty { order("findStop", id: find.page) } else { order("findText", id: find.page, text: find.query, n: forward ? 1 : 0) }
    }

    func closeFind() {
        guard let find = pageTurn.find else { return }
        pageTurn.find = nil
        order("findStop", id: find.page, n: 1)
        if find.page == shownPage { order("focusPage") }
    }

    // MARK: Another program

    /// False: Chromium asks, with its own dialog.
    private func askForApp(_ command: ShellCommand) -> Bool {
        guard let n = command.n, let name = command.title, !name.isEmpty else { return false }
        let page = command.id.flatMap { id in littlePage?.id == id ? littlePage?.url : peeks[id]?.url ?? store.item(id)?.tab?.url }
        let ask = AppLinks.ask(app: name, initiator: command.url, rememberable: command.on == true, pageHost: page.flatMap { URL(string: $0)?.host })
        let always = ask.alwaysAllow.map { [DialogAction($0, role: .secondary)] } ?? []
        // The sheet has no box to tick: "Always allow" is a button, as "Quit, and don't ask again" is.
        return self.ask(DesktopDialog(title: ask.title, message: ask.message, actions: [DialogAction(L10n.tr("Open \(name)")), .cancel] + always)) { [shared] button, _ in
            shared.tellEngine("answerApp", text: button == 0 ? "open" : button == 2 ? "always" : "cancel", n: n)
        }
    }
}

extension Shared {
    /// Asks the page whether it still has the screen, for as long as it does.
    func watchScreen(of id: UUID) {
        guard screenAsks[id] == nil else { return }
        screenAsks[id] = (0, 0)
        Task { @MainActor [weak self] in
            while self?.askScreen(of: id) == true { try? await Task.sleep(for: .seconds(DesktopPageTaken.askEvery)) }
        }
    }

    /// One question at a time: a page too busy to answer would keep them all, and `asks` holds only so many. False: it let go.
    private func askScreen(of id: UUID) -> Bool {
        guard taken[id]?.hasScreen == true, let last = screenAsks[id] else {
            screenAsks[id] = nil
            return false
        }
        if asks[last.n] != nil, last.waited < DesktopPageTaken.turnsWaited {
            screenAsks[id]?.waited += 1
            return true
        }
        asks[last.n] = nil
        ask(id, DesktopPageTaken.hasScreenExpression) { [weak self] says in
            guard let self, var taken = self.taken[id] else { return }
            let letGo = taken.answers(hasScreen: says == "true")
            if taken != self.taken[id] { self.taken[id] = letGo ? nil : taken }
        }
        screenAsks[id] = (asked, 0)
        return true
    }

    /// Several come each second while a film plays, and nearly all change nothing.
    func answersScreen(_ command: ShellCommand) -> Bool {
        guard command.do == .evaluated, let n = command.title.flatMap({ Int($0) }) else { return false }
        return screenAsks.values.contains { $0.n == n }
    }

    /// The engine has the page no more.
    func pageWent(_ id: UUID) {
        popups[id] = nil
        popupsAllowed.remove(id)
        pageAsks[id] = nil
        crashed[id] = nil
        taken[id] = nil
        reader.left(id)
        icons.gone(id)
        for shell in windows.values {
            shell.pageTurn.link.gone(id)
            if shell.pageTurn.find?.page == id { shell.pageTurn.find = nil }
            if shell.pageTurn.history?.page == id { shell.pageTurn.history = nil }
            if shell.capture?.page == id { shell.endCapture() }
            if shell.portrait?.page == id { shell.endPortrait() }
        }
    }
}
