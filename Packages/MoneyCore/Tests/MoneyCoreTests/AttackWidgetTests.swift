import Foundation
import Testing
@testable import MoneyCore

// The widget's file against the ledger, on each of the days it is meant for.
struct AttackWidgetTests {
    // Made-up ledgers, written on made-up days, read back from the file, and compared for 62 days.
    // covers: FR-STO-002, FR-WID-001, FR-DBT-001, FR-SUM-001
    @Test(arguments: 1...60)
    func theWidgetAgreesWithTheLedgerForItsWholeLife(seed: Int) throws {
        var dice = Dice(seed)
        let today = dice.pick([goldenDay, day("2028-02-28"), day("2028-02-29"), day("2027-01-31"), day("2026-12-31"), day("2027-01-01"), day("2027-06-30")])
            .adding(days: dice.int(0...2))
        let ledger = Ledger.random(&dice, today: today)
        let snapshot = try #require(WidgetSnapshot(data: WidgetSnapshot(ledger, today: today).data))
        let hidden = try #require(WidgetSnapshot(data: WidgetSnapshot(ledger, today: today, hidesAmounts: true).data))
        #expect(snapshot == WidgetSnapshot(ledger, today: today) && snapshot.lastDay == today.adding(days: 62))
        #expect(snapshot.goalRemaining == ledger.goalProgress.remaining)
        #expect(snapshot.goalLevel.isFull == ledger.goalProgress.level.isFull)
        for offset in 0...62 {
            let date = today.adding(days: offset), expected = ledger.payments(after: date, through: snapshot.lastDay)
            #expect(snapshot.netWorth(on: date) == ledger.netWorth(today: date).amount, "day \(offset)")
            #expect(snapshot.lake(on: date) == ledger.netWorth(today: date).lake, "day \(offset)")
            #expect(snapshot.remainingDebt(on: date) == ledger.remainingDebt(today: date), "day \(offset)")
            #expect(snapshot.nextPayments(on: date) == expected, "day \(offset)")
            #expect(hidden.nextPayments(on: date).map(\.day) == expected.map(\.day), "day \(offset)")
            #expect(hidden.netWorth(on: date) == nil && hidden.remainingDebt(on: date) == nil)
            // What one plan still asks for is what the Borç screen says.
            for debt in ledger.debts {
                #expect(snapshot.nextPayments(on: date).first { $0.debtID == debt.id }?.day
                        == debt.status(today: date).nextPayment.flatMap { $0 <= snapshot.lastDay ? $0 : nil })
            }
        }
    }

    // "Far enough for the next two instalments of every plan": on the day it is written, whatever that day is.
    // covers: FR-WID-001, FR-CAL-001
    @Test func sixtyTwoDaysHoldTwoInstalments() {
        for start in stride(from: 0, to: 1_500, by: 1) {
            let today = day("2026-12-29").adding(days: start)
            for first in [1, 15, 28, 29, 30, 31] {
                let debt = Debt(id: "d", name: "D", count: 600, monthly: 1, firstPayment: Month(today).adding(-3).day(first)), paid = debt.status(today: today).paid
                if debt.paymentDay(paid + 1) > today.adding(days: 62) { Issue.record("\(today), paid on day \(first)"); return }
            }
        }
    }

    // A file cut off or changed is no snapshot, never a wrong figure: the widget then asks to open the app.
    // covers: FR-STO-002
    @Test func aDamagedSnapshotIsNoSnapshot() throws {
        var ledger = Ledger.oneOfEach
        ledger.debts.append(Debt(id: "e", name: "E", count: 2, monthly: 7, firstPayment: goldenDay.adding(days: 3)))
        let data = WidgetSnapshot(ledger, today: goldenDay).data
        for length in 0..<(data.count - 1) { #expect(WidgetSnapshot(data: data.prefix(length)) == nil) }
        let fields = try #require(try JSONValue(data).object)
        for key in fields.keys {
            for other in [nil, .null, .array([.null]), .object([:])] as [JSONValue?] {
                var changed = fields
                changed[key] = other
                #expect(WidgetSnapshot(data: JSONValue.object(changed).data) == nil, "\(key)")
            }
        }
        let payment = try #require(fields["payments"]?.array?.first?.object)
        #expect(fields["cash"] != nil && fields["cashChanges"] != nil, "the loop above took each of them away")
        var halfADay = fields
        halfADay["cashChanges"] = .array([.object(["day": .string("2026-12-30")])])
        #expect(WidgetSnapshot(data: JSONValue.object(halfADay).data) == nil)
        for key in payment.keys {
            var changed = fields, changedPayment = payment
            changedPayment[key] = nil
            changed["payments"] = .array([.object(changedPayment)])
            #expect(WidgetSnapshot(data: JSONValue.object(changed).data) == nil, "\(key)")
        }
    }
}
