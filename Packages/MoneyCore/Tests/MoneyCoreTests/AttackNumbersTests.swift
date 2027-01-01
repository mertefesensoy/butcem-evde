import Foundation
import Testing
@testable import MoneyCore

// Tiny, huge, negative and impossible numbers, and the arithmetic under every figure.
struct AttackNumbersTests {
    static let keypads = [NumberInput(separator: ","), NumberInput(separator: "."), NumberInput(separator: "٫")]

    // `Decimal` itself against whole-number arithmetic: Linux and iOS each have their own.
    // covers: FR-NUM-001
    @Test func decimalAgreesWithWholeNumbers() {
        var dice = Dice(3)
        for _ in 0..<4_000 {
            let a = dice.int(1...2_000_000_000), b = dice.int(1...2_000_000_000), product = Decimal(a) * Decimal(b)
            #expect(product.exactText == String(a * b))
            #expect(product / Decimal(b) == Decimal(a))
            #expect((Decimal(a) - Decimal(b)).exactText == String(a - b))
            // Eight places, as crypto units have.
            let unit = n("0.00000001")
            #expect((Decimal(a) * unit) * (Decimal(b) * unit) == product * unit * unit)
            #expect((Decimal(a) * unit + Decimal(b)) - Decimal(b) == Decimal(a) * unit)
            let third = Decimal(a) / Decimal(b)
            #expect((third * Decimal(b) - Decimal(a)).magnitude <= n("1e-20"))
        }
        #expect((0..<10).reduce(Decimal(0)) { sum, _ in sum + n("0.1") } == 1)
        #expect((n("100000000000000000") + n("0.01") - n("100000000000000000")).exactText == "0.01")
        #expect((n("100000000000000000") + n("1e-38")).isNaN == false)
    }

    // Months left = the remaining kuruş ÷ the monthly kuruş, rounded up, for sums that divide evenly and
    // for those that don't. One month too many would be a wrong date on the lake.
    // covers: FR-GOL-002
    @Test func theTimeLeftIsRoundedUpExactly() {
        var dice = Dice(4)
        for i in 0..<4_000 {
            let monthly = dice.int(1...3_000_000)
            let remaining = i % 2 == 0 ? monthly * dice.int(1...400) : dice.int(1...300_000_000)
            let expected = (remaining + monthly - 1) / monthly
            let goal = GoalProgress.example(price: Decimal(remaining) / 100, monthly: Decimal(monthly) / 100)
            #expect(goal.timeLeft()?.months == (expected < 12_000 ? expected : nil), "\(remaining) at \(monthly)")
        }
    }

    // covers: FR-GOL-001, FR-GOL-002, FR-LAK-001, FR-LAK-003
    @Test func goalsThatAreZeroPassedOrNeverReached() {
        for saved in [0, 100, -100] as [Decimal] {
            let none = GoalProgress.example(price: 0, saved: saved, monthly: 100)
            #expect(!none.isSet && !none.isReached && none.ratio == 0 && !none.level.isFull && none.timeLeft() == nil)
            #expect(none.trial.range.lowerBound < none.trial.range.upperBound)
        }
        let passed = GoalProgress.example(price: 100, saved: 250, monthly: 10)
        #expect(passed.isReached && passed.remaining == 0 && passed.timeLeft() == MonthSpan(months: 0) && turkish.progress(passed.level) == "%250,0")
        #expect(passed.reachedMonth(today: goldenDay) == Month(goldenDay))
        for monthly in [0, -5] as [Decimal] {
            let never = GoalProgress.example(price: 100, saved: 1, monthly: monthly)
            #expect(never.timeLeft() == nil && never.reachedMonth(today: goldenDay) == nil && never.trial.start == 100)
        }
        let slow = GoalProgress.example(price: n("100000000000000000"), monthly: n("0.01"))
        #expect(slow.timeLeft() == nil && slow.trial.range.upperBound == 1000)
        #expect(GoalProgress.example(price: 11_999, monthly: 1).timeLeft()?.months == 11_999)
        #expect(GoalProgress.example(price: 12_000, monthly: 1).timeLeft() == nil)
        // A kuruş left is one month, however much is saved.
        #expect(GoalProgress.example(price: 1, saved: n("0.99"), monthly: n("100000000000000000")).timeLeft()?.months == 1)
        // Owing the goal: a contribution below zero leaves more to save, and an empty lake.
        let below = GoalProgress.example(price: 100, saved: -50, monthly: 10)
        #expect(below.remaining == 150 && below.level.fraction == 0 && below.timeLeft()?.months == 15)
    }

    // Every figure of ledgers made of extreme numbers: never "not a number", never outside a drawing.
    // covers: FR-NUM-001, FR-LAK-001, FR-LAK-002, FR-LAK-003
    @Test(arguments: 1...60)
    func extremeNumbersNeverBreakAFigure(seed: Int) {
        var dice = Dice(seed)
        let extremes = ["0", "0.01", "1e-38", "0.00000001", "1", "100000000000000000", "999999999999999999", "999999999999999999.99999999999999999999",
                        "-1", "-0.01", "-999999999999999999", "0.33333333333333333333333333333333333333"].map(n)
        var ledger = Ledger()
        for i in 0..<6 {
            ledger.transactions.append(LedgerTransaction(id: "t\(i)", day: goldenDay, kind: dice.pick(TransactionKind.counted), amount: dice.pick(extremes)))
            ledger.debts.append(Debt(id: "d\(i)", name: "D", kind: dice.pick(DebtKind.allCases), count: dice.pick([1, 600]), monthly: dice.pick(extremes), firstPayment: goldenDay.adding(days: dice.int(-40...40))))
            let currency = dice.pick(Currency.allCases), quantity = dice.pick(extremes), cost = dice.pick(extremes)
            ledger.assets.append(Asset(id: "a\(i)", name: "A", kind: dice.pick(AssetKind.allCases), currency: currency, quantity: quantity, averageCost: cost,
                                       lots: [Lot(day: goldenDay, quantity: quantity, unitPrice: cost, rate: dice.pick(extremes))], price: dice.pick(extremes),
                                       priceDay: nil, dividends: dice.pick(extremes), inGoalAccount: dice.int(0...2) == 0))
        }
        ledger.settings = LedgerSettings(dollarRate: dice.pick(extremes), assetTarget: dice.pick(extremes), openingCash: dice.int(0...4) == 0 ? nil : dice.pick(extremes))
        ledger.goal = Goal(price: dice.pick(extremes), monthlySaving: dice.pick(extremes), saved: dice.pick(extremes))

        let net = ledger.netWorth(today: goldenDay), goal = ledger.goalProgress, debts = ledger.debtOverview(today: goldenDay)
        let month = ledger.thisMonth(today: goldenDay), year = ledger.years(today: goldenDay)[0], all = ledger.allHoldings
        var figures: [Decimal] = [net.owned, net.owed, net.amount, net.cash ?? 0, net.shortfall, goal.saved, goal.remaining, goal.ratio, goal.trial.start, debts.total, debts.cardTotal,
                                  month.left, month.savingsRate ?? 0, year.averageIncome, year.averageSpending, year.averageInvestment, year.savingsRate ?? 0,
                                  all.value, all.cost, all.gain, all.totalReturn, all.gainRatio ?? 0, all.targetShare ?? 0]
        for holding in all.holdings {
            figures += [holding.value, holding.cost ?? 0, holding.gain ?? 0, holding.gainRatio ?? 0, holding.ownGain, holding.ownGainRatio ?? 0,
                        holding.targetShare ?? 0, holding.dividends, holding.asset.purchaseRate ?? 0]
        }
        for (i, figure) in figures.enumerated() {
            #expect(!figure.isNaN && figure.drawable.isFinite, "figure \(i)")
            for format in [turkish, english] {
                for text in [format.whole(figure), format.twoPlaces(figure), format.quantity(figure), format.price(figure), format.percent(figure), format.compact(figure)] {
                    #expect(!text.contains("N") && text != "-0" && !text.isEmpty, "\(text)")
                }
            }
        }
        var levels = [goal.level.fraction, all.gainRatio.map { WaterLevel(ratio: $0).fraction } ?? 0]
        if case .water(let level) = net.lake { levels.append(level.fraction) }
        if case .water(let level) = month.savingsBowl { levels.append(level.fraction) }
        levels += debts.cardPlan.map(\.shareOfLargest) + ledger.categories(in: Month(goldenDay), kinds: TransactionKind.counted).map(\.shareOfLargest)
        levels += (debts.cards + debts.others + debts.finished).map(\.level.fraction)
        #expect(levels.allSatisfy { (0...1).contains($0) })
        #expect(goal.trial.range.lowerBound > 0 && goal.trial.range.upperBound.isFinite)
        #expect(goal.level.isFull == (goal.isSet && goal.ratio >= 1))
    }

    // covers: FR-SUM-001, FR-LAK-002
    @Test func moreDebtThanAssets() {
        var ledger = Ledger()
        ledger.put(Asset(id: "a", name: "A", kind: .cash, currency: .lira, quantity: 100, averageCost: 1, price: 1, priceDay: nil))
        for (monthly, lake) in [(n("100.01"), SummaryLake.debtIsLarger), (100, .water(WaterLevel(ratio: 0))), (n("99.99"), .water(WaterLevel(ratio: n("0.0001"))))] {
            ledger.debts = [Debt(id: "d", name: "D", count: 1, monthly: monthly, firstPayment: goldenDay.adding(days: 1))]
            #expect(ledger.netWorth(today: goldenDay).amount == 100 - monthly)
            #expect(ledger.netWorth(today: goldenDay).lake == lake)
        }
    }

    // What a field shows is what it reads, on every keypad, also when it is typed again by hand.
    // covers: FR-NUM-002, FR-NUM-004
    @Test func whatAFieldShowsIsWhatItReads() throws {
        var dice = Dice(5)
        for _ in 0..<1_500 {
            let value = dice.amount(dice.pick([0, 9, 999, 1_000, 999_999_999]), places: dice.int(0...10))
            for input in Self.keypads {
                #expect(try NumberField(value, input: input).optional() == value)
                if value != 0 { #expect(input.read(input.text(for: value)) == .success(value)) }
            }
        }
    }

    // Pasting a figure as either language writes it gives that figure, or a question that contains it. Only
    // the keypad's own separator, once and alone, is taken at its word (ADR-0013).
    // covers: FR-NUM-002, FR-NUM-005
    @Test func pastedFiguresAreReadOrAsked() {
        var dice = Dice(6)
        for _ in 0..<1_500 {
            let value = dice.amount(dice.pick([9, 999, 999_999, 999_999_999]), places: dice.int(0...4))
            for (format, own) in [(turkish, Character(",")), (english, Character("."))] {
                let text = format.quantity(value)
                for input in Self.keypads.prefix(2) {
                    let separators = text.filter { $0 == "," || $0 == "." }
                    // On the other keypad a single group mark is that keypad's decimal mark.
                    if input.separator != own, separators.count == 1, separators.first == input.separator { continue }
                    switch input.read(text) {
                    case .success(let read): #expect(read == value, "\(text) on \(input.separator)")
                    case .failure(.ambiguous(let small, let large)): #expect(small == value || large == value, "\(text) on \(input.separator)")
                    case .failure(let problem): Issue.record("\(text) on \(input.separator): \(problem)")
                    }
                }
            }
        }
    }

    // Two places, against text put together from whole kuruş.
    // covers: FR-NUM-005
    @Test func grouping() {
        var dice = Dice(7)
        for _ in 0..<1_500 {
            let kurus = dice.int(0...dice.pick([99, 99_999, 999_999_999_999])), lira = String(kurus / 100)
            var grouped = ""
            for (i, digit) in lira.enumerated() {
                if i > 0, (lira.count - i) % 3 == 0 { grouped += "." }
                grouped.append(digit)
            }
            let rest = kurus % 100, expected = "\(grouped),\(rest < 10 ? "0" : "")\(rest)", value = Decimal(kurus) / 100
            #expect(turkish.twoPlaces(value) == expected)
            #expect(turkish.twoPlaces(-value) == (kurus == 0 ? expected : "-" + expected))
        }
    }

    // A loss too small to show is zero, not "minus zero".
    // covers: FR-NUM-005
    @Test func thereIsNoMinusZero() {
        for tiny in ["-0.0001", "-0.0004", "-0.00000000000001"].map(n) {
            for (text, expected) in [(turkish.twoPlaces(tiny), "0,00"), (turkish.whole(tiny), "0"), (turkish.signed(tiny), "0"), (turkish.percent(tiny), "%0,0"),
                                     (turkish.percent(tiny, signed: true), "%0,0"), (turkish.compact(tiny), "0"), (turkish.lira(tiny), "0 TL")] {
                #expect(text == expected)
            }
        }
    }

    // covers: FR-NUM-002
    @Test func otherDigitsAndPlaces() throws {
        for name in ["ar_EG", "fa_IR", "tr_TR", "en_US", "de_CH", "hi_IN", "ar_SA"] {
            let input = NumberInput(locale: Locale(identifier: name))
            #expect(input.read("12\(input.separator)345") == .success(n("12.345")), "\(name)")
            #expect(input.read("١٢\(input.separator)٣٤٥") == .success(n("12.345")), "\(name)")
            #expect(input.read("۱۲\(input.separator)۳۴۵") == .success(n("12.345")), "\(name)")
            #expect(try NumberField(n("0.00000019"), input: input).required() == n("0.00000019"))
        }
        for text in ["½", "²", "Ⅻ", "一", "1\u{301}", "-1", "−1", "+1", "1e3", "0x1", "NaN", "inf", "∞", "1/2"] {
            for input in Self.keypads { #expect(input.read(text) == .failure(.notANumber), "\(text)") }
        }
    }

    // A long number pasted by mistake is an answer, not a wait.
    // covers: FR-NUM-002
    @Test func aVeryLongNumber() {
        let nines = String(repeating: "9", count: 50_000)
        for input in Self.keypads {
            #expect(input.read(nines) == .failure(.tooLarge))
            #expect(input.read("0" + String(input.separator) + nines) == .success(1))
            #expect(input.read(String(repeating: "0", count: 50_000) + "7") == .success(7))
        }
    }
}
