import MoneyCore
import SwiftUI

/// The last two years side by side; with large text one under the other. No arrows and no
/// colours: which one is better is not for the app to say.
struct YearComparison: View {
    let years: [YearSummary]
    let language: Language
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Line: Identifiable {
        let id: Int
        let name: String
        let value: (YearSummary) -> String
    }

    private var lines: [Line] {
        let format = NumberFormat(language: language)
        return [
            Line(id: 0, name: String(localized: "Tasarruf oranı")) { $0.savingsRate.map { format.percent($0) } ?? String(localized: "Gelir yazılmamış") },
            Line(id: 1, name: String(localized: "Aylık ort. gelir")) { format.lira($0.averageIncome) },
            Line(id: 2, name: String(localized: "Aylık ort. gider")) { format.lira($0.averageSpending) },
            Line(id: 3, name: String(localized: "Aylık ort. yatırım")) { format.lira($0.averageInvestment) },
        ]
    }

    var body: some View {
        if years.count < 2 || typeSize >= .xLarge {
            ForEach(lines) { line in
                VStack(alignment: .leading, spacing: Space.tight) {
                    if years.count < 2 {
                        ForEach(years) { AmountRow(Text(verbatim: line.name), line.value($0)) }
                    } else {
                        Text(verbatim: line.name)
                        ForEach(years) { year in
                            Text(verbatim: "\(year.year): \(line.value(year).unbroken)")
                                .monospacedDigit()
                                .accessibilityLabel(Text(verbatim: "\(year.year): \(line.value(year).spoken)"))
                        }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } else {
            Grid(alignment: .trailing, horizontalSpacing: Space.medium, verticalSpacing: Space.medium) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(years) { Text(verbatim: String($0.year)).font(.headline) }
                }
                .accessibilityHidden(true)
                ForEach(lines) { line in
                    GridRow {
                        Text(verbatim: line.name)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .gridColumnAlignment(.leading)
                            .accessibilityHidden(true)
                        ForEach(years) { year in
                            Text(verbatim: line.value(year))
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .accessibilityLabel(Text(verbatim: "\(line.name), \(year.year), \(line.value(year).spoken)"))
                        }
                    }
                }
            }
            .padding(.vertical, Space.tight)
        }
    }
}
