import Foundation
import MoneyCore

/// When a goal would be reached, or why that can't be said (FR-GOL-002, docs/design/screens/hedef.md).
enum GoalForecast: Equatable {
    case reached
    /// No monthly saving has been entered.
    case noSaving
    /// More than 99 years: a date that far away says nothing.
    case tooLong
    case expected(in: Month, after: MonthSpan)

    static let longest = MonthSpan(months: 99 * 12)

    /// - Parameter monthly: what is saved each month; the goal's own figure when nil.
    init(_ progress: GoalProgress, saving monthly: Decimal? = nil, today: Day) {
        if progress.isReached {
            self = .reached
        } else if (monthly ?? progress.goal.monthlySaving) <= 0 {
            self = .noSaving
        } else if let span = progress.timeLeft(saving: monthly), span <= Self.longest,
                  let month = progress.reachedMonth(today: today, saving: monthly) {
            self = .expected(in: month, after: span)
        } else {
            self = .tooLong
        }
    }

    /// "2030 Temmuz'da olur", or why there is no date.
    func headline(in language: Language) -> String {
        switch self {
        case .reached: String(localized: "Göl doldu")
        case .noSaving: String(localized: "Aylık birikim yazılmamış")
        case .tooLong: String(localized: "99 yıldan uzun sürer")
        case .expected(let month, _): String(localized: "\(month.whenText(in: language)) olur")
        }
    }

    /// "3 yıl 7 ay". Nil when there is no date either.
    func duration(in language: Language) -> String? {
        guard case .expected(_, let span) = self else { return nil }
        return span.text(in: language)
    }
}
