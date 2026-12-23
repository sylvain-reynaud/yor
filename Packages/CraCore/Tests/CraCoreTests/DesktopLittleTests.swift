import Foundation
import Testing
@testable import CraCore
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// The Little Windows of Windows and Linux (DesktopLittle.swift).
@Suite struct DesktopLittleTests {
    private let screen = CGRect(x: 0, y: 30, width: 1920, height: 1050), now = Date(timeIntervalSince1970: 1_000_000)

    @Test func itsSize() {
        #expect(DesktopLittle.size(saved: nil) == DesktopLittle.defaultSize && DesktopLittle.size(saved: "nonsense") == DesktopLittle.defaultSize)
        #expect(DesktopLittle.size(saved: "{1000, 700}") == DesktopLittle.defaultSize, "the old default")
        #expect(DesktopLittle.size(saved: "{800, 600}") == CGSize(width: 800, height: 600))
        #expect(DesktopLittle.size(saved: "{100, 5000}") == CGSize(width: 480, height: 5000))
        #expect(DesktopLittle.saved(CGSize(width: 812.4, height: 600)) == "{812, 600}")
        #expect(DesktopLittle.size(saved: DesktopLittle.saved(.init(width: 812, height: 640))) == CGSize(width: 812, height: 640))
    }

    /// The Mac's frames, turned over: the same distance from the top of the screen.
    @Test func itsPlaceIsTheMacsWithYDown() {
        let up = CGRect(x: 0, y: -1080, width: 1920, height: 1050)
        for others in 0...2 {
            let mac = LittleWindowPlacement.frame(size: .init(width: 800, height: 600), screen: up, cascade: others)
            let here = DesktopLittle(card: false, dark: true, now: now).place(size: .init(width: 800, height: 600), screen: screen, others: others)
            #expect(here.minX == mac.minX && here.width == mac.width && here.height == mac.height && here.minY - screen.minY == up.maxY - mac.maxY)
        }
        let little = DesktopLittle(card: false, dark: true, now: now)
        let first = little.place(size: .init(width: 800, height: 600), screen: screen, others: 0), second = little.place(size: .init(width: 800, height: 600), screen: screen, others: 1)
        #expect(second.minY > first.minY, "the next one is lower")
        let card = DesktopLittle(card: true, dark: true, now: now).place(size: .init(width: 800, height: 600), screen: screen, others: 0)
        #expect(card.size == CGSize(width: 490, height: 329) && screen.contains(card))
    }

    /// Sway tells one with a page by a size no other browser window asks for, and tells the card by its own.
    @Test func onSwayOnlyOneWithAPageAsksForTheSmallestSize() {
        let page = DesktopLittle(card: false, dark: true, now: now), card = DesktopLittle(card: true, dark: true, now: now)
        for others in 0...2 {
            let usual = page.place(size: DesktopLittle.defaultSize, screen: screen, others: others)
            let asked = page.place(size: DesktopLittle.defaultSize, screen: screen, others: others, onSway: true)
            #expect(asked.size == CGSize(width: 480, height: 360) && asked.size == DesktopLittle.minSize)
            #expect(asked.maxX == usual.maxX && asked.minY == usual.minY, "in the same top right corner")
            #expect(usual == page.place(size: DesktopLittle.defaultSize, screen: screen, others: others, onSway: false) && usual.size != asked.size)
            #expect(card.place(size: DesktopLittle.defaultSize, screen: screen, others: others, onSway: true) == card.place(size: DesktopLittle.defaultSize, screen: screen, others: others))
        }
    }

    @Test func theCompanionsLockIsNamedAfterItsSway() {
        let on = ["SWAYSOCK": "/run/user/1000/sway-ipc.1000.42.sock", "XDG_RUNTIME_DIR": "/run/user/1000"]
        #expect(DesktopLittle.swayCompanionLock(environment: on) == "/run/user/1000/yor-sway-sway-ipc.1000.42.sock.lock")
        for missing in ["SWAYSOCK", "XDG_RUNTIME_DIR"] {
            var off = on
            off[missing] = nil
            #expect(DesktopLittle.swayCompanionLock(environment: off) == nil)
            off[missing] = ""
            #expect(DesktopLittle.swayCompanionLock(environment: off) == nil)
        }
    }

    @Test func anotherProgramAsksForAnEmptyOne() {
        #expect(DesktopLittle.isCommand("cra-boost:little-window") && DesktopLittle.isCommand("Cra-Boost:Little-Window"))
        for other in ["", "cra-boost:", "cra-boost:cut", "cra-boost:little-window2", "cra-boost:little-window/", " cra-boost:little-window", "https://little-window"] {
            #expect(!DesktopLittle.isCommand(other))
        }
    }

    @Test func aCardGrowsOnceFromItsTopRightCorner() {
        var little = DesktopLittle(card: true, dark: true, now: now)
        let card = CGRect(x: 1400, y: 60, width: 490, height: 329)
        let grown = little.expand(from: card, to: .init(width: 800, height: 600), screen: screen)
        #expect(grown.map { $0.maxX == card.maxX && $0.minY == card.minY && $0.size == CGSize(width: 800, height: 600) } == true)
        #expect(!little.isCard && little.expand(from: card, to: .init(width: 800, height: 600), screen: screen) == nil)
        var gone = DesktopLittle(card: true, dark: true, now: now)
        #expect(gone.leave() && !gone.leave())
        #expect(gone.expand(from: card, to: .init(width: 800, height: 600), screen: screen) == nil, "a card fading out opens nothing")
    }

    @Test func leftAloneItExpires() {
        var little = DesktopLittle(card: false, dark: true, now: now)
        let later = now.addingTimeInterval(6 * 3600 + 60)
        #expect(little.expired(.sixHours, now: later) && !little.expired(.sixHours, now: now.addingTimeInterval(60)))
        little.became(key: true, at: now)
        #expect(!little.expired(.sixHours, now: later), "the one in use stays")
        little.became(key: false, at: later)
        #expect(!little.expired(.sixHours, now: later.addingTimeInterval(60)))
    }

    @Test func promotingClosesItsMenus() {
        var little = DesktopLittle(card: false, dark: true, now: now)
        (little.menuOpen, little.extensionsOpen) = (true, true)
        little.promote()
        #expect(little.promoted && !little.menuOpen && !little.extensionsOpen)
    }

    /// Held: 1 Ctrl (the Mac's ⌘), 2 Alt (⌥), 4 Shift.
    @Test func clicksInAPeekAndInALittleWindow() {
        let settings = AppSettings(), url = "https://a.example/"
        func link(_ asked: DesktopLittle.Asked, _ held: Int, _ place: WindowLinkClick.Place, age: Double = 0.1, incognito: Bool = false, opener: Bool = false) -> WindowLinkClick.Outcome? {
            DesktopLittle.link(url, asked, held: held, age: age, in: place, settings: settings, incognito: incognito, keepsOpener: opener)
        }
        #expect(link(.link, 0, .peek) == nil && link(.link, 0, .littleWindow) == nil)
        // Alt.
        #expect(link(.download, 2, .peek) == .splitWithTab && link(.download, 2, .littleWindow) == .loadsHere)
        #expect(link(.download, 0, .peek) == nil && link(.download, 2, .peek, age: 9) == nil, "a real download")
        // Ctrl+Alt.
        #expect(link(.split, 3, .peek) == .littleWindow && link(.split, 3, .littleWindow) == .littleWindow)
        #expect(link(.split, 3, .peek, incognito: true) == .splitWithTab && link(.split, 3, .littleWindow, incognito: true) == .loadsHere)
        // Shift.
        #expect(link(.window, 4, .peek) == .newWindow && link(.window, 4, .littleWindow) == .newWindow)
        // Ctrl, or the middle button.
        #expect(link(.behind, 1, .littleWindow) == .loadsHere && link(.behind, 1, .peek) == nil)
        // target=_blank, and a script that keeps its window.
        #expect(link(.newTab, 0, .littleWindow) == .loadsHere && link(.newTab, 0, .littleWindow, opener: true) == nil && link(.newTab, 0, .peek) == nil)
    }

    @Test func clicksInATab() {
        var settings = AppSettings()
        func link(_ asked: DesktopLittle.Asked, _ held: Int, _ url: String = "https://a.example/", age: Double = 0.1, incognito: Bool = false) -> WindowLinkClick.Outcome? {
            DesktopLittle.tabLink(url, asked, held: held, age: age, settings: settings, incognito: incognito)
        }
        #expect(link(.split, 3) == .littleWindow && link(.split, 3, incognito: true) == .splitWithTab)
        #expect(link(.download, 2) == .splitWithTab && link(.newTab, 7) == .splitWithTab)
        #expect(link(.download, 2, "blob:https://a.example/1") == nil && link(.download, 2, age: -1) == nil && link(.download, 0) == nil)
        #expect(link(.behind, 1) == nil && link(.window, 4) == nil && link(.link, 2) == nil)
        settings.littleWindowOnOptionCommandClick = false
        #expect(link(.split, 3) == .splitWithTab)
    }

    @Test func aMiddleClickInASplitAddsAPane() {
        var settings = AppSettings()
        func adds(_ asked: DesktopLittle.Asked = .behind, held: Int = 8, age: Double = 0.1, panes: Int = 2, limit: Int = 4, url: String = "https://a.example/") -> Bool {
            DesktopLittle.middleClickAddsPane(url, asked, held: held, age: age, panes: panes, limit: limit, settings: settings)
        }
        #expect(!adds())
        settings.splitMiddleClickAddsPane = true
        #expect(adds())
        // Ctrl-click and Ctrl-middle-click open behind too; Shift with the middle button, in front.
        #expect(!adds(held: 1) && !adds(held: 9) && !adds(.newTab, held: 12) && !adds(held: 0))
        #expect(!adds(age: -1) && !adds(age: 3) && !adds(panes: 1) && !adds(panes: 4) && !adds(url: "mailto:a@a.example"))
        #expect(DesktopLittle.modifiers(held: 8) == 0 && DesktopLittle.tabLink("https://a.example/", .behind, held: 8, age: 0.1, settings: settings, incognito: false) == nil)
    }

    @Test func theOpenInMenuListsTheTargetFirstOrLastAsTheMacDoes() {
        let spaces = ["A", "B", "C"].map {
            Space(id: UUID(), title: $0, emoji: "", theme: SpaceTheme.presets[0], favoritesContainerID: UUID(), pinnedContainerID: UUID(), todayContainerID: UUID(),
                  createdAt: now)
        }
        let rows = DesktopLittle.rows(spaces, target: spaces[1].id, dark: true)
        #expect(rows.map(\.id) == LittleMoveMenu.order(spaces.map(\.id), target: spaces[1].id))
        #expect(rows.allSatisfy { $0.fill.hasPrefix("#") && !$0.ink.isEmpty })
    }

    @Test func itsColours() {
        let dark = DesktopLittle(card: false, dark: true, now: now).tones(space: SpaceTheme.presets[0]), light = DesktopLittle(card: false, dark: false, now: now).tones(space: SpaceTheme.presets[0])
        #expect(!dark.light && dark != light)
        #expect(dark.pill.hasPrefix("rgb(") && dark.padlockTile.hasPrefix("rgb(from "))
    }

    @Test func theInterfaceDrawsCraCoresLittleWindow() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appending(path: "desktop/ui/src/little.json")
        if ProcessInfo.processInfo.environment["CRA_UPDATE_LOOK"] != nil { try DesktopLittle.json.write(to: file, atomically: true, encoding: .utf8) }
        #expect(try String(contentsOf: file, encoding: .utf8) == DesktopLittle.json)
    }
}
