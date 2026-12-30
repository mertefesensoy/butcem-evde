import XCTest

/// A screen the app can be opened on, by the names in App/Debug/LaunchOptions.swift.
struct Screen {
    let name: String
    let option: String

    static let tabs = ["ozet", "aylar", "yatirim", "hedef", "borc"].map { Screen(name: $0, option: "-tab") }

    /// The screens that exist. CI passes them as `TEST_RUNNER_SCREENS="ozet -tab,yeni-kayit -sheet"`, from
    /// scripts/ci/screens.mjs, so a new screen is tested as soon as it calls `.ready()`. In Xcode: the tabs.
    static func built() throws -> [Screen] {
        guard let list = ProcessInfo.processInfo.environment["SCREENS"] else { return tabs }
        let screens = list.split(separator: ",").map { $0.split(separator: " ").map(String.init) }.map { Screen(name: $0[0], option: $0[1]) }
        try XCTSkipIf(screens.isEmpty, "no screen calls .ready() yet")
        return screens
    }
}

extension XCUIApplication {
    /// Starts the app on this screen, with the sample ledger on 29 December 2026 and nothing moving, and
    /// waits until the screen says that it's up. Fails the test if it never does. Without the keyboard, one
    /// that opens is closed again at once.
    @MainActor
    static func open(
        _ screen: Screen, language: String = "tr", largestText: Bool = false, keyboard: Bool = true,
        file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-sample", "1", "-today", "2026-12-29", "-still", "1", screen.option, screen.name,
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US",
        ]
        if largestText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if ProcessInfo.processInfo.environment["HIDENAME"] != nil { app.launchArguments.append("-hidename") }
        if !keyboard { app.launchArguments += ["-nokeyboard", "1"] }
        app.launch()
        XCTAssertTrue(app.isReady(on: screen), "\(screen.name) was never ready", file: file, line: line)
        return app
    }

    /// CI's simulators can need minutes for the first start, so this waits long; it returns as soon as it's up.
    @MainActor
    func isReady(on screen: Screen, timeout: TimeInterval = 180) -> Bool {
        descendants(matching: .any).matching(identifier: "ready").matching(NSPredicate(format: "label == %@", screen.name))
            .firstMatch.waitForExistence(timeout: timeout)
    }
}
