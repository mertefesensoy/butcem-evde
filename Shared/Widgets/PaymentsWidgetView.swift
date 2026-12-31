import MoneyCore
import SwiftUI
import WidgetKit

/// The next day with instalments, and what falls on it (FR-DBT-001).
struct PaymentsWidgetView: View {
    let entry: SnapshotEntry
    let family: WidgetFamily
    @Environment(\.redactionReasons) private var redaction
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let snapshot = entry.snapshot {
            let coming = snapshot.nextPayments(on: entry.day)
            if let day = coming.first?.day {
                payments(coming.filter { $0.day == day }, on: day, isLocked: snapshot.hidesAmounts || redaction.contains(.privacy))
            } else {
                WidgetMessage("Taksit yok")
            }
        } else {
            WidgetMessage("Güncellemek için uygulamayı aç")
        }
    }

    @ViewBuilder private func payments(_ payments: [Payment], on day: Day, isLocked: Bool) -> some View {
        let format = NumberFormat(language: .ofApp), language = Language.ofApp
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: day.shortText(in: language)).font(.headline).shrinksInWidget(.headline).widgetAccentable()
                Text("\(payments.count) taksit").font(.subheadline).shrinksInWidget(.subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        case .systemMedium where !isLocked:
            ViewThatFits(in: .vertical) {
                rows(payments, 3, day, format)
                rows(payments, 2, day, format)
                rows(payments, 1, day, format)
                summary(payments, day, format, isLocked: false)
            }
        default:
            summary(payments, day, format, isLocked: isLocked)
        }
    }

    /// With large text the number of instalments goes, never the amount. Locked there is no amount.
    private func summary(_ payments: [Payment], _ day: Day, _ format: NumberFormat, isLocked: Bool) -> some View {
        func page(count: Bool) -> some View {
            VStack(alignment: .leading, spacing: Space.tight) {
                Text("Sıradaki taksit").quiet().font(.subheadline).shrinksInWidget(.subheadline)
                Text(verbatim: day.shortText(in: .ofApp)).font(.title2.bold()).shrinksInWidget(.title2).widgetAccentable()
                Spacer(minLength: 0)
                if count {
                    HStack(spacing: Space.tight) {
                        Text("\(payments.count) taksit").font(.subheadline).shrinksInWidget(.subheadline)
                        Spacer(minLength: 0)
                        OwnSymbol(.cardPayment, bead: Palette.gider, size: 20)
                    }
                }
                if !isLocked {
                    Text(verbatim: format.price(payments.total, in: .lira))
                        .font(.subheadline.weight(.semibold))
                        .shrinksInWidget(.subheadline)
                        .monospacedDigit()
                        .accessibilityLabel(Text(verbatim: format.price(payments.total, in: .lira).spoken))
                        .isPrivate()
                }
            }
            .lineLimit(1)
            .dynamicTypeSize(...WidgetText.largestLine)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        return ViewThatFits(in: .vertical) {
            page(count: true)
            page(count: isLocked)
        }
    }

    /// At accessibility text sizes the amount goes under the name: beside it, a letter or two of the name were left.
    private func rows(_ payments: [Payment], _ count: Int, _ day: Day, _ format: NumberFormat) -> some View {
        let isStacked = typeSize.isAccessibilitySize
        let row = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.small))
        return VStack(alignment: .leading, spacing: Space.tight) {
            Text("Sıradaki taksit, \(day.shortText(in: .ofApp))")
                .font(.headline)
                .lineLimit(1)
                .shrinksInWidget(.headline)
                .dynamicTypeSize(...WidgetText.largestFigure)
                .widgetAccentable()
            Spacer(minLength: 0)
            ForEach(Array(payments.prefix(count).enumerated()), id: \.offset) { _, payment in
                row {
                    Text(verbatim: payment.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: format.price(payment.amount, in: .lira))
                        .monospacedDigit()
                        .lineLimit(1)
                        .shrinksInWidget(.subheadline)
                        .fixedSize(horizontal: !isStacked, vertical: false)
                        .accessibilityLabel(Text(verbatim: format.price(payment.amount, in: .lira).spoken))
                }
                .font(.subheadline)
                .isPrivate()
                .accessibilityElement(children: .combine)
            }
            if payments.count > count {
                Text("ve \(payments.count - count) taksit daha").quiet().font(.footnote)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
