import MoneyCore
import SwiftUI

/// Every category of a kind: a new one, the person's own words, then the built-in ones.
struct CategoryPage: View {
    let kind: TransactionKind
    let own: [TransactionCategory]
    let chosen: TransactionCategory?
    let choose: @MainActor (TransactionCategory) -> Void
    @State private var search = ""
    @State private var typed = ""

    var body: some View {
        List {
            Section {
                HStack(spacing: Space.medium) {
                    TextField(text: $typed, prompt: Text("Yeni kategori").quiet()) { Text("Yeni kategori") }
                        .submitLabel(.done)
                        .onSubmit(add)
                        .frame(minHeight: 44)
                        .accessibilityLabel(Text("Yeni kategori"))
                    if !typed.withoutEdges.isEmpty {
                        Button(action: add) { Text("Ekle").isTallEnoughToTap() }.buttonStyle(.borderless)
                    }
                }
            }
            rows(own)
            rows(kind.builtInCategories.map { TransactionCategory($0) })
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle("Kategori")
        .navigationBarTitleDisplayMode(.inline)
        .ready(.categories)
    }

    @ViewBuilder private func rows(_ categories: [TransactionCategory]) -> some View {
        let found = search.isEmpty ? categories : categories.filter { $0.label.localizedStandardContains(search) }
        if !found.isEmpty {
            Section {
                ForEach(found) { category in
                    let isChosen = category == chosen
                    Button { choose(category) } label: {
                        SymbolRow(category.drawing, bead: kind.bead) {
                            HStack {
                                Text(verbatim: category.label).foregroundStyle(Color.primary)
                                Spacer()
                                if isChosen { Image(systemName: "checkmark").foregroundStyle(Palette.gol).fontWeight(.semibold) }
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
    }

    private func add() {
        guard !typed.withoutEdges.isEmpty else { return }
        choose(TransactionCategory(typed: typed, for: kind, label: \.label))
    }
}
