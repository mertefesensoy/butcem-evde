import Charts
import MoneyCore
import SwiftUI

/// Income, spending and investing of the last twelve months. The three bars of a month always stand in this
/// order, so the place says what the colour says.
struct TwelveMonthsChart: View {
    let months: [MonthSummary]
    let language: Language
    /// The short name of the month under the finger: unique among twelve months in a row.
    @State private var selected: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    private struct Series: Identifiable {
        let name: String
        let color: Color
        let value: (MonthSummary) -> Decimal
        var id: String { name }
    }

    private var series: [Series] {
        [Series(name: TransactionKind.income.label, color: Palette.gelir, value: \.income),
         Series(name: TransactionKind.spending.label, color: Palette.gider, value: \.spending),
         Series(name: TransactionKind.investment.label, color: Palette.yatirim, value: \.investment)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.medium) {
            legend
            chart.frame(height: typeSize.isAccessibilitySize ? 280 : 210)
            if typeSize.isAccessibilitySize, let first = months.first, let last = months.last {
                // Names under the bars would print over each other at this size.
                Text(verbatim: "\(first.month.name(in: language)) – \(last.month.name(in: language))")
                    .quiet().font(.caption).accessibilityHidden(true)
            }
            selection
        }
        .padding(.vertical, Space.small)
    }

    private var legend: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.tight))
            : AnyLayout(HStackLayout(spacing: Space.standard))
        return layout {
            ForEach(series) { one in
                HStack(spacing: Space.small) {
                    Circle().fill(one.color).frame(width: 10, height: 10)
                    Text(verbatim: one.name).font(.subheadline)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var chart: some View {
        let format = NumberFormat(language: language)
        return Chart {
            ForEach(months) { month in
                ForEach(series) { one in
                    let amount = one.value(month)
                    BarMark(x: .value("Ay", month.month.shortName(in: language)), y: .value("Tutar", amount.drawable))
                        .position(by: .value("Tür", one.name))
                        .foregroundStyle(by: .value("Tür", one.name))
                        .opacity(selected == nil || selected == month.month.shortName(in: language) ? 1 : 0.35)
                        .accessibilityLabel(Text(verbatim: "\(month.month.name(in: language)), \(one.name)"))
                        .accessibilityValue(Text(verbatim: format.lira(amount).spoken))
                }
            }
        }
        .chartForegroundStyleScale(domain: series.map(\.name), range: series.map(\.color))
        .chartLegend(.hidden)
        .chartXSelection(value: $selected)
        .chartXAxis {
            AxisMarks(values: labelledMonths) { mark in
                AxisValueLabel {
                    // iOS 27.2 marks all twelve whatever `values` says, so the name asks once more. iOS 26.5 doesn't.
                    if let name = mark.as(String.self), labelledMonths.contains(name) { Text(verbatim: name).quiet().font(.caption) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: typeSize.isAccessibilitySize ? 2 : 4)) { mark in
                AxisGridLine()
                AxisValueLabel {
                    if let value = mark.as(Double.self) { Text(verbatim: format.compact(Decimal(value))).quiet().font(.caption) }
                }
            }
        }
        .accessibilityLabel(Text("Son 12 ayın geliri, gideri ve yatırımı"))
    }

    /// Every second one, counted from this month backwards, so that this month always has its name.
    private var labelledMonths: [String] {
        if typeSize.isAccessibilitySize { return [] }
        return months.enumerated().filter { ($0.offset - months.count + 1) % 2 == 0 }.map { $0.element.month.shortName(in: language) }
    }

    /// The line under the bars. It keeps the room of its longest month, so that nothing below it moves at a tap.
    private var selection: some View {
        ZStack(alignment: .topLeading) {
            if let longest = months.max(by: { text(of: $0).count < text(of: $1).count }) { amounts(of: longest).hidden() }
            if let month = months.first(where: { $0.month.shortName(in: language) == selected }) {
                amounts(of: month)
            } else {
                Text("Bir aya dokun, tutarlarını gör.").quiet()
            }
        }
        .font(.subheadline)
        // The audio graph and the bars already say it.
        .accessibilityHidden(true)
    }

    private func amounts(of month: MonthSummary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: month.month.name(in: language)).fontWeight(.semibold)
            Text(verbatim: text(of: month))
        }
    }

    private func text(of month: MonthSummary) -> String {
        let format = NumberFormat(language: language)
        return String(localized: "Gelir \(format.lira(month.income).unbroken), gider \(format.lira(month.spending).unbroken), yatırım \(format.lira(month.investment).unbroken)")
    }
}
