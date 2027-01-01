import Foundation
import MoneyCore
import SwiftUI
import Testing
import UIKit
@testable import Sip

/// Which days a widget is drawn for, and when it stops trusting its figures.
struct WidgetEntryTests {
    private let today = Day(year: 2026, month: 12, day: 29)!
    private var now: Date { today.date() }

    // covers: FR-WID-001
    @Test func aTimelineChangesOnPaymentDays() {
        let snapshot = WidgetSnapshot(.sample(today: today), today: today)
        let entries = SnapshotEntry.timeline(for: snapshot, from: now)
        #expect(entries.first?.date == now)
        #expect(entries.map(\.day) == entries.map(\.day).sorted())
        #expect(entries.contains { $0.day == Day(year: 2027, month: 1, day: 10)! && $0.snapshot != nil })
        // The last entry asks to open the app, because the snapshot knows no later instalments.
        #expect(entries.last?.day == snapshot.lastDay.adding(days: 1))
        #expect(entries.last?.snapshot == nil)
    }

    // covers: FR-WID-001
    @Test func anInstalmentLeavesTheDebtOnItsDay() throws {
        let snapshot = WidgetSnapshot(.sample(today: today), today: today)
        let before = try #require(snapshot.remainingDebt(on: today)), after = try #require(snapshot.remainingDebt(on: Day(year: 2027, month: 1, day: 10)!))
        #expect(before == 70_100)
        // 70.100 less the 8.150 of 10 January. Written out: inside #expect a sum of two literals is an Int, and
        // the comparison with a Decimal is then false even for the same number.
        #expect(after == 61_950)
        #expect(snapshot.netWorth(on: today) == 214_400)
    }

    /// A salary that is entered ahead reaches the widget on its day, without the app being opened.
    // covers: FR-WID-001, FR-CSH-001
    @Test func aRecordDatedAheadCountsFromItsDay() throws {
        let payday = Day(year: 2027, month: 1, day: 15)!
        var ledger = Ledger.sample(today: today)
        ledger.put(LedgerTransaction(day: payday, kind: .income, category: TransactionCategory(.salary), amount: 60_000))
        let snapshot = WidgetSnapshot(ledger, today: today)
        #expect(SnapshotEntry.timeline(for: snapshot, from: now).contains { $0.day == payday && $0.snapshot != nil })
        let before = try #require(snapshot.netWorth(on: Day(year: 2027, month: 1, day: 14)!)), after = try #require(snapshot.netWorth(on: payday))
        #expect(after - before == 60_000)
    }

    // covers: FR-WID-001
    @Test func withoutASnapshotItAsksToOpenTheApp() {
        #expect(SnapshotEntry.timeline(for: nil, from: now).map(\.snapshot) == [nil])
    }

    // covers: FR-WID-001
    @Test func aLinkNamesItsTab() throws {
        let url = try #require(WidgetLink.url("borc"))
        #expect(WidgetLink.tab(in: url).flatMap(AppTab.init(rawValue:)) == .debts)
    }
}

/// Whether the texts of a small widget fit the narrowest one there is: 141 points on a zoomed iPhone SE, less the
/// system's margins. iOS gives widgets every text size up to AX5.
@MainActor
struct WidgetTextTests {
    private let room: CGFloat = 141 - 2 * 16

    private static let sizes: [UIContentSizeCategory] = [
        .extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge, .accessibilityMedium,
        .accessibilityLarge, .accessibilityExtraLarge, .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge,
    ]

    private func sizes(upTo largest: DynamicTypeSize) -> [UIContentSizeCategory] {
        Self.sizes.filter { size in DynamicTypeSize(size).map { $0 <= largest } ?? false }
    }

    private func width(_ text: String, _ style: UIFont.TextStyle, _ size: UIContentSizeCategory, isBold: Bool = false) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: size)
        let points = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).pointSize
        let font = isBold ? UIFont.monospacedDigitSystemFont(ofSize: points, weight: .bold) : UIFont.systemFont(ofSize: points)
        return (text as NSString).size(withAttributes: [.font: font]).width
    }

    // covers: FR-WID-001
    @Test(arguments: ["%43,9", "%0,000001", "12.214.400 TL", "-12.214.400 TL", "999.999.999.999 TL"])
    func aFigureIsNeverCutOff(figure: String) {
        let allowed = sizes(upTo: WidgetText.largestFigure)
        #expect(allowed.count == 8)
        for size in allowed {
            #expect(width(figure, .title2, size, isBold: true) * WidgetText.smallestFigureScale <= room)
        }
    }

    // covers: FR-WID-001
    @Test(arguments: [
        "Güncellemek için uygulamayı aç", "Uygulama kilidi gizliyor", "Kilidi açınca görünür", "Henüz hedef yok", "Henüz kayıt yok",
    ])
    func noWordOfASentenceIsBroken(sentence: String) {
        let allowed = sizes(upTo: WidgetText.largestSentence)
        #expect(allowed.count == 5)
        for size in allowed {
            for word in sentence.split(separator: " ") { #expect(width(String(word), .subheadline, size) <= room) }
        }
    }

    /// Apple's smallest text in a widget is 11 points.
    // covers: FR-WID-001, NFR-A11Y-003
    @Test func noTextShrinksUnderElevenPoints() {
        let styles: [UIFont.TextStyle] = [.title2, .title3, .headline, .subheadline, .footnote, .caption1, .caption2]
        for size in Self.sizes {
            guard let typeSize = DynamicTypeSize(size) else { Issue.record("no such size"); continue }
            for style in styles {
                let points = UIFont.preferredFont(forTextStyle: style, compatibleWith: UITraitCollection(preferredContentSizeCategory: size)).pointSize
                let scale = WidgetText.smallestScale(of: style, at: typeSize)
                #expect(scale <= 1 && points * scale >= min(points, 11) - 0.01, "\(style.rawValue) at \(typeSize)")
            }
        }
    }

    /// The smallest form of the last line; below that the whole line goes.
    // covers: FR-LAK-003
    @Test func whatIsLeftFitsUpToTensOfMillions() {
        #expect(width("504.700 TL kaldı", .footnote, .large) <= room)
        #expect(width("12.504.700 TL kaldı", .caption2, .large) <= room)
    }

    /// Unlocking the phone shows nothing while the app's own lock is on, so the widget mustn't promise it.
    // covers: FR-WID-001
    @Test func aHiddenAmountSaysWhichLockHidesIt() {
        let today = Day(year: 2026, month: 12, day: 29)!
        let snapshot = WidgetSnapshot(.sample(today: today), today: today, hidesAmounts: true)
        #expect(snapshot.netWorth(on: today) == nil)
        #expect(NetWorthWidgetView.whyHidden(byApp: snapshot.hidesAmounts) == "Uygulama kilidi gizliyor")
        #expect(NetWorthWidgetView.whyHidden(byApp: false) == "Kilidi açınca görünür")
    }

    /// The widget's lake stands where the one on Özet does, also when money in hand is below zero or more than
    /// everything owned is missing, and the line in its sky says what is missing.
    // covers: FR-LAK-002, FR-CSH-004
    @Test(arguments: [15_000, 0, -12_400, -500_000] as [Decimal])
    func theNetWorthWidgetHasTheLakeOfOzet(cash: Decimal) throws {
        let day = Day("2026-12-29")!
        var ledger = Ledger.sample(today: day)
        ledger.setCashInHand(cash, today: day)
        let net = ledger.netWorth(today: day), snapshot = WidgetSnapshot(ledger, today: day)
        #expect(snapshot.netWorth(on: day) == net.amount && snapshot.lake(on: day) == net.lake)
        let missing = try #require(NetWorthWidgetView.Missing(snapshot, on: day))
        #expect(missing.name == (cash < 0 ? "Eldeki para" : "Kalan borç"))
        #expect(missing.amount == (cash < 0 ? cash : net.debt))
    }

    // covers: FR-LAK-002
    @Test func withoutDebtNothingIsMissing() {
        let day = Day("2026-12-29")!
        var ledger = Ledger()
        ledger.setCashInHand(10, today: day)
        #expect(NetWorthWidgetView.Missing(WidgetSnapshot(ledger, today: day), on: day) == nil)
    }
}
