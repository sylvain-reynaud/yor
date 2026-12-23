import Foundation

/// What a page has taken on Windows and Linux: the screen, the pointer, the keyboard (ExclusiveAccessNotice), and what Cra says of
/// it, with Esc named as this keyboard writes it.
public struct DesktopPageTaken: Equatable, Sendable {
    private var notices = ExclusiveAccessNotices()
    private var escape = KeyboardLockEscape()
    /// The page's own answers since Chrome's last notice: whether one said it has the screen, and how many before it said not.
    private var seen = false
    private var unseen = 0

    /// What a page says of itself: true while it has the screen, one of its frames too.
    public static let hasScreenExpression = "!!document.fullscreenElement"
    /// How often it is asked, in seconds.
    public static let askEvery: TimeInterval = 0.2
    /// The answers a page that never said it has the screen is given: Chrome's notice comes before the page knows.
    public static let unseenAnswers = 10
    /// How many times `askEvery` a page too busy to answer is waited for before it is asked anew.
    public static let turnsWaited = 10

    public init() {}

    /// The page has the screen: the interface under it shows nothing but what it says.
    public var hasScreen: Bool { [.fullscreen, .fullscreenPointerLock, .keyboardLock].contains(notices.current) }
    public var isNothing: Bool { notices.current == .none }

    /// Chrome's notice; what to say now, if anything. `windowWasFull`: the person had made the window full screen, and knows the way out.
    public mutating func takes(_ type: Int, force: Bool, windowWasFull: Bool, little: Bool) -> String? {
        let notice = ExclusiveAccessNotice(rawValue: type) ?? .none
        if notice != .keyboardLock { escape.reset() }
        (seen, unseen) = (false, 0)
        guard let toast = notices.update(notice, force: force, inLittleWindow: little), !(windowWasFull && toast == .exitFullscreen) else { return nil }
        return toast.text.replacingOccurrences(of: "⎋", with: L10n.tr("Esc")).replacingOccurrences(of: "'esc'", with: L10n.tr("Esc"))
    }

    /// The page's answer to `hasScreenExpression`. True: it let go. In a window that was full screen already, Chrome's notice is
    /// then the window's, which names no page.
    public mutating func answers(hasScreen has: Bool) -> Bool {
        guard hasScreen else { return false }
        if has {
            seen = true
            return false
        }
        unseen += 1
        guard seen || unseen >= Self.unseenAnswers else { return false }
        self = DesktopPageTaken()
        return true
    }

    /// Esc pressed at `time`. Only a page that holds the keyboard has it counted: Chromium leaves any other's full screen itself.
    public mutating func pressesEscape(at time: TimeInterval, offerTime: TimeInterval) -> KeyboardLockEscape.Outcome? {
        notices.current == .keyboardLock ? escape.press(at: time, offerTime: offerTime) : nil
    }

    public static let again = L10n.tr("Esc \(KeyboardLockEscape.againText)")
}

extension LinkHandlerSites {
    /// What the engine tells: each loaded profile's rows by its folder, ordered as the list shows them.
    public static func told(_ json: String) -> [String: [Site]] {
        guard let folders = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: [[String: Any]]] else { return [:] }
        return folders.mapValues { ordered($0.compactMap(Site.init(row:))) }
    }
}
