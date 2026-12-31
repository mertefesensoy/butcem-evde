import Testing
@testable import Sip

struct LaunchOptionsTests {
    @Test func aPlainStartAsksForNothing() throws {
        #expect(try LaunchOptions(arguments: ["-plain", "1"]).plain)
        #expect(try LaunchOptions(arguments: ["-nokeyboard", "1"]).noKeyboard)
        let options = try LaunchOptions(arguments: ["/Sip.app/Sip", "-NSTreatUnknownArgumentsAsOpen", "NO"])
        #expect(options == LaunchOptions())
        #expect(options.startTab == .summary)
    }

    @Test func everyArgumentIsRead() throws {
        let options = try LaunchOptions(arguments: [
            "Sip", "-AppleLanguages", "(tr)", "-sample", "1", "-today", "2026-12-29", "-tab", "borc",
            "-sheet", "para-ekle", "-still", "1", "-moment", "380",
        ])
        #expect(options == LaunchOptions(
            sample: true, today: "2026-12-29", tab: .debts, sheet: .addMoney, still: true, moment: 380))
        #expect(options.startTab == .debts)
    }

    @Test func aSheetBringsItsTab() throws {
        #expect(try LaunchOptions(arguments: ["-sheet", "para-ekle"]).startTab == .goal)
    }

    @Test(arguments: [["-tab", "özet"], ["-sheet", "nothing"], ["-moment", "soon"], ["-moment", "-1"]])
    func anUnknownValueIsAnErrorAndNotAnotherScreen(arguments: [String]) {
        #expect(throws: LaunchOptions.Unreadable.self) { try LaunchOptions(arguments: arguments) }
    }

    @Test func noTwoScreensShareAName() {
        let names = AppTab.allCases.map(\.rawValue) + AppSheet.allCases.map(\.rawValue)
        #expect(Set(names).count == names.count)
    }
}
