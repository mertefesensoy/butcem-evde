import MoneyCore
import SwiftUI

/// Net worth on the day of the entry. No bowl: nothing here is ever "done".
struct NetWorthWidgetView: View {
    let entry: SnapshotEntry
    @Environment(\.redactionReasons) private var redaction

    var body: some View {
        if let snapshot = entry.snapshot {
            if snapshot.isEmpty {
                WidgetMessage("Henüz kayıt yok")
            } else if !redaction.contains(.privacy), let amount = snapshot.netWorth(on: entry.day),
                      let owed = snapshot.remainingDebt(on: entry.day) {
                open(amount, owed: owed, isPartial: snapshot.isDollarRateMissing)
            } else {
                hidden(Self.whyHidden(byApp: snapshot.hidesAmounts))
            }
        } else {
            WidgetMessage("Güncellemek için uygulamayı aç")
        }
    }

    /// With the app's lock on there is no amount in the snapshot, so unlocking the phone wouldn't show it.
    static func whyHidden(byApp: Bool) -> LocalizedStringKey {
        byApp ? "Uygulama kilidi gizliyor" : "Kilidi açınca görünür"
    }

    private func hidden(_ why: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text("Net varlık").font(.headline)
            Text(why).quiet().font(.subheadline)
            Spacer(minLength: 0)
        }
        .minimumScaleFactor(0.6)
        .dynamicTypeSize(...WidgetText.largestSentence)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func open(_ amount: Decimal, owed: Decimal, isPartial: Bool) -> some View {
        let format = NumberFormat(language: .ofApp)
        func page(debt: Bool) -> some View {
            VStack(alignment: .leading, spacing: Space.tight) {
                (isPartial ? Text("Net varlık, eksik") : Text("Net varlık"))
                    .quiet()
                    .font(.subheadline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...WidgetText.largestLine)
                Text(verbatim: format.lira(amount))
                    .asWidgetFigure()
                    .accessibilityLabel(Text(verbatim: format.lira(amount).spoken))
                    .isPrivate()
                Spacer(minLength: 0)
                if debt && owed > 0 {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Kalan borç")
                        Text(verbatim: format.lira(owed)).monospacedDigit().accessibilityLabel(Text(verbatim: format.lira(owed).spoken))
                    }
                    .font(.footnote)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Palette.ikincil)
                    .isPrivate()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        return ViewThatFits(in: .vertical) {
            page(debt: true)
            page(debt: false)
        }
        .accessibilityElement(children: .combine)
    }
}
