import MoneyCore
import SwiftUI

/// "Şu an elinde ne kadar var?" (FR-CSH-002). The answer isn't stored: it moves the opening amount, so that money in
/// hand is the answer today and the records go on from there.
struct CashInHandForm: View {
    @State private var amount = NumberField(input: .keypad)
    /// As it was when the form opened: saving changes it while the sheet is still closing.
    private let now: Decimal?
    private let hasCashAsset: Bool
    @Environment(AppModel.self) private var model

    init(_ ledger: Ledger, today: Day) {
        now = ledger.cashInHand(today: today)
        hasCashAsset = ledger.assets.contains { $0.kind == .cash }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: Space.small) {
                        Text("Şu an elinde ne kadar var?").font(.headline).multilineTextAlignment(.center)
                        AmountField(amount: $amount)
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                Section {
                    // It starts empty and not with this figure: whoever comes here wants to write another one.
                    if let now { AmountRow(Text("Şimdi görünen"), NumberFormat(language: model.language).lira(now)) }
                } footer: {
                    VStack(alignment: .leading, spacing: Space.small) {
                        Text("Cüzdanındaki ve banka hesabındaki paranın toplamını yaz. Sonrası kayıtlarınla kendiliğinden değişir.").quiet()
                        if hasCashAsset { Text("Nakit varlık olarak eklediklerini katma, onlar ayrıca sayılır.").quiet() }
                    }
                }
            }
            .listSectionSpacing(.compact)
            .formPage("Eldeki para", button: "Kaydet", hasChanges: !amount.isEmpty, startsAt: .amount) { model throws(FieldProblem) in
                let answer = try amount.answered(.amount), today = model.today
                return model.change { $0.setCashInHand(answer, today: today) }
            }
        }
    }
}
