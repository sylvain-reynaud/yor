#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation

/// A Little Window on Windows and Linux (LittleWindowController): what it is, where it goes, and the strip the interface
/// draws. Its rules are the Mac's; frames here have `y` going down.
public struct DesktopLittle: Equatable, Sendable {
    /// LittleMetrics.
    public static let defaultSize = CGSize(width: 1400, height: 900)
    public static let minSize = CGSize(width: 480, height: 360)
    static let legacyDefaultSize = CGSize(width: 1000, height: 700)

    public var target: LittleWindowTarget
    /// Ctrl+Alt+N's: only its command bar, until a row opens a page.
    public private(set) var isCard: Bool
    /// The appearance it opened in, which it keeps (#1178).
    public let openedDark: Bool
    /// The "Open in" menu is up.
    public var menuOpen = false
    /// The extensions' menu is up.
    public var extensionsOpen = false
    /// On its way out: nothing else is done with it.
    public private(set) var leaving = false
    /// Its page went to a tab: nothing is kept of it in the archive.
    public private(set) var promoted = false
    public private(set) var download = LittleDownloadCard()
    private var isKey = false
    private var lastUsed: Date

    public init(space: UUID? = nil, card: Bool, dark: Bool, now: Date) {
        target = LittleWindowTarget(requested: space)
        (isCard, openedDark, lastUsed) = (card, dark, now)
    }

    // MARK: Places

    private static func flipped(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: -r.maxY, width: r.width, height: r.height) }

    /// The size it was left at (AppSettings' littleWindowSize), or the default.
    public static func size(saved: String?) -> CGSize {
        // NSStringFromSize's "{1400, 900}", which the Mac writes; its reader isn't on every platform CraCore builds for.
        let sides = (saved ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "{} ")).split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard sides.count == 2, sides[0] > 0, sides[1] > 0 else { return defaultSize }
        let s = CGSize(width: sides[0], height: sides[1])
        return s == legacyDefaultSize ? defaultSize : CGSize(width: max(minSize.width, s.width), height: max(minSize.height, s.height))
    }

    /// `size` as the Mac saves it.
    public static func saved(_ size: CGSize) -> String { "{\(Int(size.width.rounded())), \(Int(size.height.rounded()))}" }

    /// Where it opens on a screen with room for `screen`, `others` of them shown. `onSway`: one with a page asks for `minSize`
    /// from the same top right corner, less than a browser window may have: that is how desktop/linux/sway tells it, and gives it its real size.
    public func place(size: CGSize, screen: CGRect, others: Int, onSway: Bool = false) -> CGRect {
        let up = Self.flipped(screen)
        let usual = Self.flipped(isCard ? LittleCard.frame(in: up) : LittleWindowPlacement.frame(size: size, screen: up, cascade: others))
        return onSway && !isCard ? CGRect(origin: CGPoint(x: usual.maxX - Self.minSize.width, y: usual.minY), size: Self.minSize) : usual
    }

    /// A row opened a page: the whole window, its top right corner where the card's was; nil when it isn't one.
    public mutating func expand(from card: CGRect, to size: CGSize, screen: CGRect) -> CGRect? {
        guard isCard, !leaving else { return nil }
        isCard = false
        return Self.flipped(LittleCard.expanded(from: Self.flipped(card), to: size, in: Self.flipped(screen)))
    }

    // MARK: Its life

    /// Whether it goes now; it goes once.
    public mutating func leave() -> Bool {
        defer { leaving = true }
        return !leaving
    }

    public mutating func promote() {
        promoted = true
        closeMenus()
    }

    public mutating func closeMenus() { (menuOpen, extensionsOpen) = (false, false) }

    public mutating func became(key: Bool, at now: Date) {
        isKey = key
        lastUsed = now
    }

    /// Left alone long enough to be archived (AppDelegate.archiveIdleLittleWindows).
    public func expired(_ rule: LittleWindowArchive, now: Date) -> Bool { rule.expired(lastUsed: lastUsed, now: now, isKey: isKey) }

    public mutating func downloads(_ id: UInt32, running: Bool) { download.report(id, running: running) }

    /// The file desktop/linux/sway's run.sh leaves for the Sway its companion places windows on; nil: not on Sway.
    public static func swayCompanionLock(environment: [String: String]) -> String? {
        guard let sway = environment["SWAYSOCK"], !sway.isEmpty, let folder = environment["XDG_RUNTIME_DIR"], !folder.isEmpty else { return nil }
        return "\(folder)/yor-sway-\(sway.split(separator: "/").last ?? "").lock"
    }

    // MARK: Links

    /// Whether another program's link asks for an empty Little Window, as Ctrl+Alt+N does. The scheme is one the engine hands over.
    public static func isCommand(_ url: String) -> Bool { url.lowercased() == "cra-boost:little-window" }

    /// The keys held at a click, as the engine tells them, as AppKit's flags: ⌘ is Ctrl.
    public static func modifiers(held: Int) -> UInt {
        var keys: KeyChord.Modifiers = []
        if held & 1 != 0 { keys.insert(.command) }
        if held & 2 != 0 { keys.insert(.option) }
        if held & 4 != 0 { keys.insert(.shift) }
        return keys.rawValue
    }

    /// A link in a tab's page the engine means to open behind it, middle-clicked in a split: a new pane, with the switch on.
    /// The engine tells the middle button among the keys.
    public static func middleClickAddsPane(_ url: String, _ asked: Asked, held: Int, age: TimeInterval, panes: Int, limit: Int, settings: AppSettings) -> Bool {
        asked == .behind && held & 8 != 0
            && LinkSplitClick.middleClickAddsPane(url, enabled: settings.splitMiddleClickAddsPane, panes: panes, limit: limit, clickAge: age, modifiers: modifiers(held: held))
    }

    /// How the engine means to open a clicked link.
    public enum Asked: String, Sendable { case link, newTab, window, behind, split, download }

    /// What a click in a Peek or a Little Window does where it isn't what the engine asked for. `keepsOpener`: a script's
    /// window.open that holds on to its page.
    public static func link(_ url: String, _ asked: Asked, held: Int, age: TimeInterval, in place: WindowLinkClick.Place, settings: AppSettings,
                            incognito: Bool = false, keepsOpener: Bool = false) -> WindowLinkClick.Outcome? {
        let keys = modifiers(held: held), little = settings.littleWindowOnOptionCommandClick && !incognito
        switch asked {
        case .link: return nil
        case .behind: return WindowLinkClick.tabBehind(url, in: place)
        case .newTab, .window:
            if let outcome = WindowLinkClick.newTabOrWindow(url, shiftClick: asked == .window, newTab: asked == .newTab, clickModifiers: keys, clickAge: age,
                                                            in: place, littleWindowSwitch: little) { return outcome }
            return place == .littleWindow && LittleWindowLinks.loadsInWindow(url, shiftClick: asked == .window, newTab: asked == .newTab, keepsOpener: keepsOpener)
                ? .loadsHere : nil
        case .split: return WindowLinkClick.outcome(of: url, clickModifiers: keys, clickAge: age, in: place, littleWindowSwitch: little)
        case .download:
            guard LinkSplitClick.opensSplit(downloadOf: url, clickModifiers: keys, clickAge: age) else { return nil }
            return WindowLinkClick.outcome(of: url, clickModifiers: keys, clickAge: age, in: place, littleWindowSwitch: little)
        }
    }

    /// What a click in a tab's page does with Alt held: a Little Window, a split, or nil for the engine's own way.
    public static func tabLink(_ url: String, _ asked: Asked, held: Int, age: TimeInterval, settings: AppSettings, incognito: Bool) -> WindowLinkClick.Outcome? {
        let keys = modifiers(held: held)
        guard asked != .link else { return nil }
        if LittleWindowTrigger.opens(url, clickModifiers: keys, clickAge: age, enabled: settings.littleWindowOnOptionCommandClick && !incognito) { return .littleWindow }
        let splits = asked == .download ? LinkSplitClick.opensSplit(downloadOf: url, clickModifiers: keys, clickAge: age)
            : LinkSplitClick.opensSplit(clickOf: url, clickModifiers: keys, clickAge: age)
        return splits ? .splitWithTab : nil
    }

    // MARK: What the interface draws

    /// The strip's and the menus' colours, in CSS.
    public struct Tones: Codable, Equatable, Sendable {
        public var light: Bool
        public var chip, chipHover, left, right, pill, pillHover, text, icon, iconHot, iconHover: String
        public var label, button, buttonBorder, buttonHover, badge, badgeText: String
        public var menuGlyph, menuPlaceholder, menuTitle, spaceName, padlock, padlockTile, highlight: String
    }

    public func tones(space theme: SpaceTheme) -> Tones {
        let t = LittleChromeTones(openedDark: openedDark, target: theme)
        func wash(_ w: LittleChromeTones.Wash) -> String {
            let v = Int((Double(w.white) * 255).rounded())
            return "rgb(\(v) \(v) \(v) / \((Double(w.alpha) * 1000).rounded() / 1000))"
        }
        let css = { (c: RGB) in DesktopPalette.css(c) }
        return Tones(light: t.light, chip: wash(t.chip), chipHover: wash(t.chipHover), left: css(t.left), right: css(t.right), pill: wash(t.pill), pillHover: wash(t.pillHover), text: css(t.text), icon: css(t.icon),
                     iconHot: css(t.iconHot), iconHover: wash(t.iconHover), label: css(t.label), button: css(t.button), buttonBorder: css(t.buttonBorder),
                     buttonHover: css(t.buttonHover), badge: css(t.badge), badgeText: css(t.badgeText), menuGlyph: css(t.menuGlyph),
                     menuPlaceholder: css(t.menuPlaceholder), menuTitle: css(t.menuTitle), spaceName: css(t.spaceName), padlock: css(t.padlock),
                     padlockTile: "rgb(from \(css(t.padlock)) r g b / 0.1)", highlight: css(t.light ? t.buttonHover : LittleExtensionsMenu.darkHighlight))
    }

    /// A row of the "Open in" menu.
    public struct SpaceRow: Codable, Equatable, Sendable {
        public var id: UUID
        public var title, emoji, fill, ink: String
    }

    public static func rows(_ spaces: [Space], target: UUID, dark: Bool) -> [SpaceRow] {
        LittleMoveMenu.order(spaces.map(\.id), target: target).compactMap { id -> Space? in spaces.first { $0.id == id } }.map { (space: Space) -> SpaceRow in
            let shown = space.theme.resolved(systemDark: dark), fill = shown.accent ?? shown.colors.first ?? "#888888"
            return SpaceRow(id: space.id, title: space.title, emoji: space.emoji, fill: fill, ink: DesktopPalette.css(LittleMoveMenu.iconColor(onTile: fill)))
        }
    }

    struct Look: Encodable {
        var bar, control, controlTop, pillGap, right, chevron, edge, back, pillLeft, pillLeftBack: Double
        var barWidth, barClose, barCloseTrailing, barCloseRadius: Double
        var cardDivider, cardCloseTrailing, cardBarRadius, cardFade: Double
        var menuWidth, menuCorner, menuHeader, menuRow, menuList, menuNone, menuTile, menuTileRadius, menuTileX, menuTextX, menuTop, menuRight: Double
        var extWidth, extCorner, extArrow, extGap, extTop, extBottom, extInset, extRow, extRowRadius, extList, extIconX, extIcon, extNameX: Double
        var downWidth, downHeight, downInset, downCorner, downBadge, downMin: Double
    }

    /// `desktop/ui/src/little.json`.
    public static var json: String {
        typealias M = LittleMoveMenu
        typealias E = LittleExtensionsMenu
        typealias D = LittleDownloadCard
        let look = Look(
            // LittleMetrics and LittleToolbarView.layout.
            bar: 46, control: 30, controlTop: 8, pillGap: 10, right: 7, chevron: 29, edge: 1, back: Double(LittleNavButtons.backLeft),
            pillLeft: Double(LittleNavButtons.pillLeft(showsBack: false)), pillLeftBack: Double(LittleNavButtons.pillLeft(showsBack: true)),
            barWidth: 500, barClose: Double(LittleCard.closeSize), barCloseTrailing: Double(LittleCard.barCloseTrailing), barCloseRadius: Double(LittleCard.closeRadius),
            cardDivider: Double(LittleCard.dividerInset), cardCloseTrailing: Double(LittleCard.closeTrailing), cardBarRadius: Double(LittleCard.barBottomRadius),
            cardFade: (LittleCard.fadeDuration * 1000).rounded(),
            menuWidth: Double(M.width), menuCorner: Double(M.cornerRadius), menuHeader: Double(M.headerHeight), menuRow: Double(M.rowHeight), menuList: Double(M.maxListHeight),
            menuNone: Double(M.noResultsHeight), menuTile: Double(M.tileSize), menuTileRadius: Double(M.tileRadius), menuTileX: Double(M.tileX), menuTextX: Double(M.textX),
            menuTop: Double(M.topInset), menuRight: Double(M.rightInset),
            extWidth: Double(E.width), extCorner: Double(E.cornerRadius), extArrow: Double(E.arrowHeight), extGap: Double(E.arrowGap), extTop: Double(E.listTop),
            extBottom: Double(E.listBottom), extInset: Double(E.rowInset), extRow: Double(E.rowHeight), extRowRadius: Double(E.rowRadius), extList: Double(E.maxListHeight),
            extIconX: Double(E.iconX), extIcon: Double(E.iconSize), extNameX: Double(E.nameX),
            downWidth: Double(D.size.width), downHeight: Double(D.size.height), downInset: Double(D.inset), downCorner: Double(D.corner), downBadge: Double(D.badge),
            downMin: Double(D.minimumWidth))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes, .prettyPrinted]
        return (try? encoder.encode(look)).map { String(decoding: $0, as: UTF8.self) + "\n" } ?? ""
    }
}
