import CraCore
import Foundation

/// A Peek's page, for the engine to keep.
struct PeekPage: Encodable {
    var id: UUID
    var url: String
    /// As ShellState.Row's: the profile of the page it opened from.
    var profile: String?

    private enum Key: String, CodingKey { case id, url, profile }
    /// An easel has no address: the engine makes no page for one.
    func encode(to encoder: Encoder) throws {
        var told = encoder.container(keyedBy: Key.self)
        try told.encode(id, forKey: .id)
        try told.encode(Easel.id(fromURL: url) == nil ? url : "", forKey: .url)
        try told.encodeIfPresent(profile, forKey: .profile)
    }
}

/// The Peek on screen (LittleWindowController+Peek): its card, its buttons and where it moves from and to.
struct PeekState: Encodable {
    struct Hold: Encodable { var call: Bool; var help: String }
    struct Press: Encodable { var control: String; var n: Int }
    var id: UUID
    var url: String
    var title: String
    var phase: DesktopPeeks.Phase
    /// x, y, width, height; none for the whole area.
    var origin: [Double]?
    var target: [Double]?
    /// Close is the Confirm pill.
    var hold: Hold?
    var press: Press?
    /// None with the address in the sidebar.
    var bar: DesktopPaneBar?
    /// It hides until it is needed.
    var floats: Bool?
    /// An easel, from the Library: it joins no split.
    var easel: Bool?
    var fill: String
    var ink: String
}

extension Shell {
    var shownPeek: DesktopPeeks.Peek? { little != nil ? nil : store.selectedTabID.flatMap { peeks.shown(over: store.paneTabIDs(for: $0)) } }
    /// The page the commands act on: the Peek's, else the tab's.
    var shownPage: UUID? { little != nil ? littlePage?.id : shownPeek?.id ?? store.selectedTabID }

    var peekState: PeekState? {
        guard let peek = shownPeek else { return nil }
        let easel = Easel.id(fromURL: peek.url) != nil
        let nav = pageNavs[peek.id] ?? PageNav(), tones = PeekControlTones(theme: store.focusedSpace.theme, darkAppearance: shownDark, systemDark: systemDark)
        let place = { (r: CGRect) in [r.minX, r.minY, r.width, r.height].map(Double.init) }
        return PeekState(id: peek.id, url: peek.url, title: peek.title, phase: peek.phase, origin: peek.origin.map(place), target: peek.target.map(place),
                         hold: peek.hold.map { .init(call: $0 == .mediaInput, help: $0.help) }, press: peekPress,
                         bar: PeekAddress.cardHasBar(showToolbar: store.settings.showToolbar, autoHidePeekToolbar: store.settings.autoHidePeekToolbar, easel: easel)
                             ? DesktopPaneBar(peek: peek.url, human: SuggestionEngine.humanURL(peek.url), back: nav.back, forward: nav.forward, loading: nav.loading, colour: ToolbarColor.hex(reported: nav.colour, remembered: nil)) : nil,
                         floats: floatsKind == .peek && !easel ? true : nil, easel: easel ? true : nil,
                         fill: DesktopPalette.css(tones.fill), ink: DesktopPalette.css(tones.ink))
    }

    /// Each Peek is on its tab, and goes with it.
    func settlePeeks() {
        guard !peeks.all.isEmpty else { return }
        peeks.settle(onScreen: store.selectedTabID.map(store.paneTabIDs) ?? []) { store.item($0) != nil }
    }

    /// AppDelegate.openPeek. The engine answers where it grows from with peekFrom.
    @discardableResult
    func openPeek(_ url: String, from source: UUID, reopened: Bool = false) -> UUID {
        let peek = peeks.open(url, from: source, reopened: reopened)
        // It has no page for the engine to look under: it grows from the whole area, at once.
        guard Easel.id(fromURL: url) == nil else {
            _ = peeks.looks(peek.id, in: .zero, pointer: .zero, age: .infinity)
            order("focusInterface")
            return peek.id
        }
        order("peekSource", id: peek.id, text: source.uuidString, n: reopened ? 1 : 0)
        return peek.id
    }

    /// AppDelegate.reopenClosedTab.
    func reopenClosed(undo: Bool = false) -> Bool {
        let outcome = store.reopenLastClosed(in: window, peek: closedPeek, undo: undo)
        pickReopened()
        if case .peek(let url, let tab)? = outcome {
            closedPeek = nil
            guard let tab, store.item(tab) != nil else { return false }
            store.selectTab(tab)
            openPeek(url, from: tab, reopened: true)
        }
        return outcome != nil
    }

    /// What the engine says of a Peek's page, as of a tab's; nil for a command that isn't about its page.
    func run(peekPage command: ShellCommand, _ id: UUID) -> Bool? {
        switch command.do {
        case .pageChanged:
            if let secure = command.on, let cert = command.x, let content = command.y {
                connections[id] = .init(secureConnection: secure, certStatus: UInt(cert), contentStatus: UInt(content))
            }
            if let url = command.url, !url.isEmpty { peeks[id]?.url = url }
            if let title = command.title { peeks[id]?.title = title }
        case .pageNav:
            pageNavs[id] = PageNav(back: command.back == true, forward: command.forward == true, loading: command.on == true, colour: command.colour).after(pageNavs[id])
        // It closed itself.
        case .closeTab: forget(id)
        case .pageAudible, .selectTab: break
        default: return nil
        }
        return true
    }

    func forget(_ id: UUID) {
        peeks[id] = nil
        pageNavs[id] = nil
        connections[id] = nil
    }

    func run(peek command: ShellCommand) -> Bool {
        guard let id = command.id else { return false }
        let place = command.width.flatMap { w in
            command.height.flatMap { h in command.x.flatMap { x in command.y.map { CGRect(x: x, y: $0, width: w, height: h) } } }
        }
        switch command.do {
        // `n`: the keys held at the page's last click, `y` seconds ago.
        case .linkOpens:
            guard let url = command.url, let asked = command.title.flatMap(DesktopLittle.Asked.init) else { return false }
            // Only another program asks for a Little Window.
            if DesktopLittle.isCommand(url) { return true }
            if DesktopBoosts.isLink(url) { offerBoost(url); return true }
            if DesktopEasels.isLink(url) { offerEasel(url); return true }
            return openLink(url, asked: asked, from: id, held: command.n ?? 0, age: command.y ?? -1, opener: command.on == true)
        // `screen`: the pointer, and the seconds since a button went down.
        case .peekFrom:
            guard let place, let at = command.screen, at.count == 3 else { return false }
            if let script = peeks.looks(id, in: place, pointer: CGPoint(x: at[0], y: at[1]), age: at[2]) { order("peekScript", id: id, text: script) }
        // `title`: what the script said, in JSON; none when it was late.
        case .peekFound: peeks.found(id, command.title)
        case .peekGoes: peeks.leaves(id, command.title, page: place ?? .zero)
        case .pageCapturing: peeks[id]?.capturing = command.on == true
        case .peek:
            guard let peek = peeks[id] else { return false }
            switch command.title {
            case "landed": peeks.landed(id)
            case "gone": peekGone(id)
            case "close": close(peek: id, by: .closeButton)
            case "background": close(peek: id, by: .background)
            // Two fingers over the page around its card [PeekSwipe]: `x` and `y` as the content moves.
            case "swipeBegan": peekSwipe.begin()
            case "swipe":
                guard let x = command.x, let y = command.y else { return false }
                _ = peekSwipe.move(dx: x, dy: y, inverted: true, at: ProcessInfo.processInfo.systemUptime)
            case "swipeEnded":
                if peekSwipe.end(at: ProcessInfo.processInfo.systemUptime) == .close { close(peek: id, by: .swipe) }
            case "expand": expand(peek, held: command.on == true)
            case "split": joinSplit(peek)
            case "goBack", "goForward", "reload", "stop", "editURL", "copyURL": perform(command.title ?? "")
            default: return false
            }
        default: return false
        }
        return true
    }

    /// LittleWindowController.attemptPeekClose, then closeWindow.
    func close(peek id: UUID, by attempt: PeekCloseAttempt) {
        guard let peek = peeks[id] else { return }
        switch peeks.close(id, by: attempt) {
        case .nothing: break
        case .holds(let time):
            guard let n = peeks[id]?.holds else { return }
            after(time) { $0.peeks.holdEnds(id, n) }
        case .drops: closedPeek = .init(url: peek.url, tabID: peek.source, closedAt: store.clock.now)
        case .asks:
            closedPeek = .init(url: peek.url, tabID: peek.source, closedAt: store.clock.now)
            if Easel.id(fromURL: peek.url) != nil { peeks.leaves(id, nil, page: .zero) } else { order("peekLeave", id: id, text: peeks.again(id)) }
            // Whatever the engine and the interface do, it goes.
            after(1) { $0.peekGone(id) }
        }
    }

    private func after(_ time: TimeInterval, _ then: @escaping @MainActor (Shell) -> Void) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(time))
            if let self { self.within { then(self) } }
        }
    }

    /// Escape with a Peek on screen (#520); nil without one.
    func escapePeek(_ phase: KeyPhase, isRepeat: Bool) -> Bool? {
        guard let peek = shownPeek, !peek.isClosing else { return nil }
        guard phase == .beforePage else {
            peeks[peek.id]?.escapes.pageLeft()
            close(peek: peek.id, by: .escape(prefersConfirmation: false))
            return true
        }
        let now = ProcessInfo.processInfo.systemUptime
        if peeks[peek.id]?.escapes.beforePage(at: now, holding: peek.hold, isRepeat: isRepeat) == true {
            close(peek: peek.id, by: .escape(prefersConfirmation: false))
            return true
        }
        if !isRepeat {
            after(PeekEscapePresses.answerTime) { shell in
                let hold = shell.peeks[peek.id]?.hold
                if shell.peeks[peek.id]?.escapes.pageKept(pressedAt: now, holding: hold) == true {
                    shell.close(peek: peek.id, by: .escape(prefersConfirmation: true))
                }
            }
        }
        return false
    }

    /// LittleWindowController.handle(action:): whether the command was the Peek's.
    func perform(peek id: String, on peek: DesktopPeeks.Peek, held: Int) -> Bool {
        if !peek.isClosing, let control = PeekControl.pressed(byAction: id), !(id == "closeTab" && commandBar.isOpen) {
            peekPress = .init(control: control.rawValue, n: (peekPress?.n ?? 0) + 1)
        }
        switch id {
        case "closeTab" where commandBar.isOpen: commandBar.close()
        case "closeTab", "closeWindow": close(peek: peek.id, by: .closeShortcut)
        case "promoteLittleWindow": expand(peek, held: false)
        case "goBack":
            switch LittleWindowBack.step(pageCanGoBack: pageNavs[peek.id]?.back == true, hasPage: true, peek: true, peekClosesOnBack: store.settings.peekClosesOnBack, by: .command) {
            case .history: order("goBack", id: peek.id)
            case .close: close(peek: peek.id, by: .escape(prefersConfirmation: false))
            case .none: break
            }
        case "copyURL":
            order("copy", text: CleanURL.withoutTrackers(peek.url))
            toast(L10n.tr("Copied Current URL"))
        case "copyURLMarkdown":
            order("copy", text: CleanURL.markdown(title: peek.title, url: peek.url))
            toast(L10n.tr("Copied URL as Markdown"))
        case "pictureInPicture": shared.togglePicture(peek.id)
        case _ where Self.engineCommands.contains(id): order(id, id: peek.id)
        case _ where id.hasPrefix("moveTabToSpace"):
            if let n = Int(id.dropFirst(14)), store.spaceOrder.indices.contains(n - 1) { expand(peek, into: store.spaceOrder[n - 1]) }
        // The rows' and the split's: kept off the tab under it.
        case "pinTab", "favoriteTab", "renameTab", "duplicateTab", "resetTab", "unloadTab", "clearToday", "nextTab", "previousTab", "revealTab",
             "collapsePinned", "collapseAllFolders", "expandAllFolders": break
        case _ where Self.splitCommands.contains(id) || id.hasPrefix("splitPane"): break
        default: return false
        }
        return true
    }

    func loadPeek(_ url: String, in id: UUID) {
        peeks[id]?.url = url
        order("navigate", id: id, text: url)
    }

    // MARK: Expand and Add To Split

    private func expand(_ peek: DesktopPeeks.Peek, held: Bool) {
        guard !peek.isClosing else { return }
        switch PeekExpand.target(commandClick: held, hasSourceTab: store.item(peek.source) != nil && Easel.id(fromURL: peek.url) == nil, settings: store.settings) {
        case .newTab: expand(peek, into: nil)
        case .sourceTab:
            forget(peek.id)
            load(peek.url, in: peek.source)
        }
        pops += 1
    }

    /// LittleWindowController.promote(to:).
    private func expand(_ peek: DesktopPeeks.Peek, into wanted: UUID?) {
        let space = wanted ?? store.focusedSpaceID, home = store.spaceID(ofItem: peek.source)
        let slot = wanted == nil && (home == nil || home == space) ? peekExpandSlot(from: peek.source, space: space) : nil
        if wanted != nil { store.focusSpace(space) }
        let tab = store.createTab(url: peek.url, title: peek.title, in: space, select: true, parent: slot?.parent, index: slot?.index, window: window,
                                  container: store.item(peek.source)?.tab?.containerID)
        give(peek, to: tab.id)
    }

    /// The Peek's page is the tab `id`'s, live as it is.
    private func give(_ peek: DesktopPeeks.Peek, to id: UUID) {
        (pageNavs[id], connections[id]) = (pageNavs[peek.id], connections[peek.id])
        shared.holders[id] = window
        order("rename", id: peek.id, text: id.uuidString)
        forget(peek.id)
    }

    /// LittleWindowController.promoteToSplit and MainWindowController.joinSplit.
    /// `link`: a page of its own beside the tab, and the Peek closes (WindowLinkClick's splitWithTab).
    func joinSplit(_ peek: DesktopPeeks.Peek, with link: String? = nil) {
        guard !peek.isClosing, let source = store.selectedTabID, Easel.id(fromURL: peek.url) == nil else { return }
        guard store.paneTabIDs(for: source).count < store.splitPaneLimit else { return toast(L10n.tr("Cannot Add New Pane")) }
        let space = store.spaceID(ofItem: source) ?? store.focusedSpaceID
        var partner = source
        // Arc leaves a pinned tab where it is: the split is a new one in Today, with a copy of its page.
        if store.isPinned(source), store.splitContaining(source) == nil, let page = store.item(source)?.tab {
            partner = store.createTab(url: page.url, title: page.savedTitle, in: space, select: false, window: window, container: page.containerID).id
        }
        let tab = store.createTab(url: link ?? peek.url, title: link == nil ? peek.title : "", in: space, select: false, window: window, container: store.item(source)?.tab?.containerID).id
        if link == nil { give(peek, to: tab) } else { forget(peek.id) }
        let split = store.splitContaining(partner).flatMap { split in
            store.addToSplit(split.id, tabID: tab, at: nil)
            return store.item(split.id)
        } ?? store.createSplit(with: [partner, tab], at: partner)
        store.selectTab(split.flatMap { store.paneID(for: tab, in: $0) } ?? tab)
    }
}
