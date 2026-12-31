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
    /// XCTest starts the app with OS_ACTIVITY_MODE "info", and Xcode has every line of that written to a terminal: some
    /// eleven thousand for one test. On a busy machine nobody reads them fast enough, and the app stands still in the
    /// middle of writing. Then a search times out (run 52702595350, where the stack dump shows it), or, most likely for
    /// the same reason, the app can't be ended for the next test (run 52710063799). No test reads the system log.
    @MainActor
    static func withoutSystemLog() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["OS_ACTIVITY_MODE"] = "disable"
        app.launchEnvironment["BROKEN"] = ProcessInfo.processInfo.environment["BROKEN"] ?? "0"
        return app
    }

    /// Starts the app on this screen, with the sample ledger on 29 December 2026 and nothing moving, and
    /// waits until the screen says that it's up. Fails the test if it never does. Without the keyboard, one
    /// that opens is closed again at once.
    @MainActor
    static func open(
        _ screen: Screen, language: String = "tr", largestText: Bool = false, keyboard: Bool = true,
        file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication.withoutSystemLog()
        app.launchArguments = [
            "-sample", "1", "-today", "2026-12-29", "-still", "1", screen.option, screen.name,
            "-AppleLanguages", "(\(language))", "-AppleLocale", language == "tr" ? "tr_TR" : "en_US",
        ]
        if largestText {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if !keyboard { app.launchArguments += ["-nokeyboard", "1"] }
        app.launch()
        XCTAssertTrue(app.isReady(on: screen), "\(screen.name) was never ready", file: file, line: line)
        return app
    }

    /// Taps this button of the question that is open (FR-STO-005). It says more than "Sil", so it can't be mistaken
    /// for the button that opened the question.
    @MainActor
    func answer(_ button: String, file: StaticString = #filePath, line: UInt = #line) {
        let answer = buttons[button].firstMatch
        XCTAssertTrue(answer.waitForExistence(timeout: 8), "nothing asked \(button)", file: file, line: line)
        answer.tap()
    }

    /// CI's simulators can need minutes for the first start, so this waits long; it returns as soon as it's up.
    @MainActor
    func isReady(on screen: Screen, timeout: TimeInterval = 180) -> Bool {
        descendants(matching: .any).matching(identifier: "ready").matching(NSPredicate(format: "label == %@", screen.name))
            .firstMatch.waitForExistence(timeout: timeout)
    }
}
