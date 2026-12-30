import MoneyCore
import SwiftUI
import WidgetKit

/// The next day with instalments, and what falls on it (FR-DBT-001).
struct PaymentsWidgetView: View {
    let entry: SnapshotEntry
    let family: WidgetFamily
    @Environment(\.redactionReasons) private var redaction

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
                Text(verbatim: day.shortText(in: language)).font(.headline).widgetAccentable()
                Text("\(payments.count) taksit").font(.subheadline)
            }
            .minimumScaleFactor(0.6)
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

    private func summary(_ payments: [Payment], _ day: Day, _ format: NumberFormat, isLocked: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text("Sıradaki taksit").quiet().font(.subheadline)
            Text(verbatim: day.shortText(in: .ofApp)).font(.title2.bold()).widgetAccentable()
            Spacer(minLength: 0)
            Text("\(payments.count) taksit").font(.subheadline)
            if !isLocked {
                Text(verbatim: format.price(payments.total, in: .lira))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .accessibilityLabel(Text(verbatim: format.price(payments.total, in: .lira).spoken))
                    .isPrivate()
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func rows(_ payments: [Payment], _ count: Int, _ day: Day, _ format: NumberFormat) -> some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(verbatim: day.longText(in: .ofApp)).font(.headline).widgetAccentable()
            Spacer(minLength: 0)
            ForEach(Array(payments.prefix(count).enumerated()), id: \.offset) { _, payment in
                HStack(alignment: .firstTextBaseline, spacing: Space.small) {
                    Text(verbatim: payment.name).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: format.price(payment.amount, in: .lira))
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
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
