import SwiftUI

/// The five tabs, in the order of the tab bar. The raw value is what `-tab` takes.
enum AppTab: String, CaseIterable, Sendable {
    case summary = "ozet"
    case months = "aylar"
    case investing = "yatirim"
    case goal = "hedef"
    case debts = "borc"
}

/// Everything that opens from a tab: sheets, pushed pages and full-screen states. The raw value is
/// what `-sheet` takes and what the pictures are called.
///
/// To add one: a case on its own line with its raw value, and its tab below. `scripts/ci` reads the
/// list from this file and takes pictures of a screen as soon as some view in `App` calls
/// `.ready(.<case>)`, so a case without a screen yet does no harm.
enum AppSheet: String, CaseIterable, Sendable {
    case newRecord = "yeni-kayit"
    case editRecord = "kayit"
    case categories = "kategoriler"
    case month = "ay"
    case search = "aylar-ara"
    case newAsset = "yeni-varlik"
    case editAsset = "varlik"
    case purchase = "alim"
    case prices = "fiyatlar"
    case newDebt = "yeni-borc"
    case editDebt = "borc-kaydi"
    case goalForm = "hedef-formu"
    case assetGoal = "varlik-hedefi"
    case cashInHand = "eldeki-para"
    case undecidedCash = "eldeki-para-sor"
    case cashBelowZero = "eldeki-para-eksi"
    case investedMoney = "yatirim-kaydi"
    case addMoney = "para-ekle"
    case goalDetails = "ayrintilar"
    case settings = "ayarlar"
    case restore = "yedek-yukle"
    case lock = "kilit"
    case cover = "ortu"
    case damagedFile = "bozuk-dosya"
    case lockedPhone = "kilitli-telefon"
    case loading = "yukleniyor"
    case widgets = "araclar"
    case emptySummary = "bos-ozet"
    case emptyMonths = "bos-aylar"
    case emptyInvesting = "bos-yatirim"
    case emptyGoal = "bos-hedef"
    case emptyDebts = "bos-borc"

    /// The tab behind it.
    var tab: AppTab {
        switch self {
        case .newRecord, .categories, .settings, .restore, .lock, .cover, .damagedFile, .lockedPhone, .widgets, .emptySummary, .loading,
             .cashInHand, .undecidedCash, .cashBelowZero, .investedMoney: .summary
        case .editRecord, .month, .search, .emptyMonths: .months
        case .newAsset, .editAsset, .purchase, .prices, .assetGoal, .emptyInvesting: .investing
        case .goalForm, .addMoney, .goalDetails, .emptyGoal: .goal
        case .newDebt, .editDebt, .emptyDebts: .debts
        }
    }
}

/// What tests and pictures ask the app for when they start it (docs/architecture/ARCHITECTURE.md, section 4).
///
/// Every build has the type, so callers need no `#if`. Only a DEBUG build reads the arguments; in a
/// release build `current` is always the plain start.
struct LaunchOptions: Equatable, Sendable {
    /// `-sample 1`: open with the sample ledger, never written to disk.
    var sample = false
    /// `-today 2026-12-29`: use this day instead of the clock. The text is for `Day(_:)`.
    var today: String?
    /// `-tab ozet`
    var tab: AppTab?
    /// `-sheet yeni-kayit`
    var sheet: AppSheet?
    /// `-still 1`: nothing moves. `stillWhenAsked()` stops SwiftUI's and UIKit's animations; a view that
    /// draws from a clock (`TimelineView`) has to look at this itself.
    var still = false
    /// `-plain 1`: the sample without its notice, as somebody sees the app with records of their own. For the
    /// App Store pictures (store/README.md).
    var plain = false
    /// `-nokeyboard 1`: the keyboard closes as soon as a field asks for it. For the audits: it hides half a
    /// form, and iOS's own keys have findings of their own.
    var noKeyboard = false
    /// `-moment 380`: show the signature moment as it is this many milliseconds after the tap.
    var moment: Int?

    /// The tab to open on: the one asked for, or the one behind the sheet asked for, or Özet.
    var startTab: AppTab { tab ?? sheet?.tab ?? .summary }

    #if DEBUG
    /// A name nobody knows stops the app at once: a picture of the wrong screen would be worse.
    static let current: LaunchOptions = {
        do {
            return try LaunchOptions(arguments: ProcessInfo.processInfo.arguments)
        } catch {
            fatalError("\(error)")
        }
    }()
    #else
    static let current = LaunchOptions()
    #endif
}

#if DEBUG
extension LaunchOptions {
    struct Unreadable: Error, Equatable, CustomStringConvertible {
        let description: String
    }

    /// Reads `-name value` pairs and ignores the names it doesn't know, because iOS and Xcode add their own.
    /// Throws when a value can't be one of ours.
    init(arguments: [String]) throws {
        self.init()
        func value(_ name: String) -> String? {
            guard let at = arguments.firstIndex(of: "-" + name), at + 1 < arguments.count else { return nil }
            return arguments[at + 1]
        }
        func oneOf<Name: RawRepresentable & CaseIterable>(_ name: String) throws -> Name? where Name.RawValue == String {
            guard let text = value(name) else { return nil }
            guard let found = Name(rawValue: text) else {
                let known = Name.allCases.map(\.rawValue).joined(separator: ", ")
                throw Unreadable(description: "-\(name) \(text): there is only \(known)")
            }
            return found
        }
        sample = value("sample") == "1"
        still = value("still") == "1"
        plain = value("plain") == "1"
        noKeyboard = value("nokeyboard") == "1"
        today = value("today")
        tab = try oneOf("tab")
        sheet = try oneOf("sheet")
        if let text = value("moment") {
            guard let milliseconds = Int(text), milliseconds >= 0 else {
                throw Unreadable(description: "-moment \(text): needs whole milliseconds")
            }
            moment = milliseconds
        }
    }
}
#endif
