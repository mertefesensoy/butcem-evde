import MoneyCore
import SwiftUI

/// "Yeni kayıt" and "Kayıt": the amount first, then a category, then "Kaydet" (FR-TRX-006).
struct TransactionForm: View {
    @State private var draft: TransactionDraft
    /// The list of all categories, or nothing. A list and not a Boolean, because it can open while the app starts
    /// (docs/implementations/2026-12-31-ayrintilar-opens-slowly.md).
    @State private var path: [Pushed]
    private let start: TransactionDraft
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    private enum Pushed { case categories }

    /// - Parameter showsAll: opens on the list of all categories, for its picture.
    init(_ draft: TransactionDraft, showsAll: Bool = false) {
        start = draft
        _draft = State(initialValue: draft)
        _path = State(initialValue: showsAll ? [.categories] : [])
    }

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                kind
                Section { AmountField(amount: $draft.amount) }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                if draft.group == .others { otherKind }
                CategorySection(draft: $draft, showAll: { path = [.categories] })
                Section {
                    DayRow(name: "Tarih", day: $draft.day, latest: draft.latestDay(today: model.today))
                    TextRow(name: "Açıklama", text: $draft.note, field: .note, prompt: "İsteğe bağlı")
                }
                if !draft.isNew, let record = model.ledger.transactions.first(where: { $0.id == draft.id }) {
                    DeleteRow(question: DeleteQuestion(record, language: model.language)) { [id = draft.id] in $0.deleteTransaction(id) }
                }
            }
            .listSectionSpacing(.compact)
            .formPage(draft.isNew ? "Yeni kayıt" : "Kayıt", button: "Kaydet", hasChanges: draft.differs(from: start),
                      startsAt: draft.isNew && path.isEmpty ? .amount : nil) { model throws(FieldProblem) in
                let record = try draft.record(today: model.today)
                guard model.change({ $0.put(record) }) else { return false }
                // One that was an investment before has had its offer.
                if draft.isNew || start.kind != .investment { model.offerAsset(for: record) }
                return true
            }
            .navigationDestination(for: Pushed.self) { _ in
                CategoryPage(kind: draft.kind, own: draft.ownCategories(in: model.ledger), chosen: draft.category) {
                    draft.chooseFromList($0)
                    path = []
                }
            }
        }
    }

    @ViewBuilder private var kind: some View {
        let choices = ForEach(TransactionDraft.Group.allCases) { Text(verbatim: $0.label).tag($0) }
        if typeSize.isAccessibilitySize {
            // Segments don't grow with the text. Without its name, there is room for categories above the keypad.
            // The text is higher than any finger, so the row does without most of its own air.
            Section { ChoiceRow(name: "Tür", selection: $draft.group, showsName: false) { choices }.padding(.vertical, -10) }
        } else {
            Section { Picker("Tür", selection: $draft.group) { choices }.pickerStyle(.segmented).labelsHidden() }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        }
    }

    private var countsCash: Bool { model.ledger.cashInHand(today: model.today) != nil }

    private var otherKind: some View {
        Section {
            ChoiceRow(name: "Hareket türü", selection: $draft.kind) {
                ForEach(TransactionKind.uncounted) { Text(verbatim: $0.label).tag($0) }
            }
        } footer: {
            VStack(alignment: .leading, spacing: Space.small) {
                Text("Bunlar gelir, gider ve yatırım toplamlarına katılmaz.").quiet()
                if countsCash { Text(draft.kind.effectOnCash).quiet() }
            }
        }
    }
}

private extension TransactionKind {
    /// What a record of a kind outside the totals does to money in hand (FR-CSH-001).
    var effectOnCash: LocalizedStringKey {
        switch self {
        case .sale: "Satış, eldeki parana eklenir. Sattığın varlığı Yatırım sekmesinde azalt ya da sil."
        case .carryOver: "Eldeki para kendiliğinden devreder; bunun için devir kaydı gerekmez."
        case .transfer, .spending, .income, .investment: "Transfer, eldeki paranı değiştirmez."
        }
    }
}

private struct CategorySection: View {
    @Binding var draft: TransactionDraft
    let showAll: @MainActor () -> Void
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        Section {
            CategoryChips(categories: draft.offered(in: model.ledger), chosen: draft.category, choose: choose, showAll: showAll)
                .listRowBackground(isLarge ? nil : Color.clear)
                .listRowInsets(isLarge ? nil : EdgeInsets())
            if let reason = focus.reason(for: .category) {
                FieldMessage(reason.text(NumberFormat(language: model.language)))
                    .listRowBackground(isLarge ? nil : Color.clear)
                    .listRowInsets(isLarge ? nil : EdgeInsets())
                    .id(FormField.category)
            }
        } footer: {
            if draft.isNew, draft.group == .investment {
                if model.ledger.cashInHand(today: model.today) == nil {
                    Text("Varlığın kendisi Yatırım sekmesinde eklenir.").quiet()
                } else {
                    Text("Bu tutar eldeki parandan çıkar. Varlığın kendisi Yatırım sekmesinde eklenir.").quiet()
                }
            }
        }
        .listRowSeparator(isLarge ? .automatic : .hidden)
        .onChange(of: draft.category) { focus.edited(.category) }
        .onChange(of: draft.kind) { focus.edited(.category) }
    }

    /// With the amount written and the category chosen, the number pad only hides the rest. Before the amount is there,
    /// it is what comes next, so it stays.
    private func choose(_ category: TransactionCategory) {
        draft.choose(category)
        if !draft.amount.isEmpty { Keyboard.close() }
    }
}
