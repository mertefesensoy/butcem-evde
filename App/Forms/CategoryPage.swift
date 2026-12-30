import MoneyCore
import SwiftUI

/// Every category of a kind: the person's own words, the built-in ones, then a new one.
struct CategoryPage: View {
    let kind: TransactionKind
    let own: [TransactionCategory]
    let chosen: TransactionCategory?
    let choose: @MainActor (TransactionCategory) -> Void
    @State private var search = ""
    @State private var typed = ""

    var body: some View {
        let word = search.withoutEdges.cut(to: TextLimit.short)
        let mine = CategoryPage.found(own, word), builtIn = CategoryPage.found(kind.builtInCategories.map { TransactionCategory($0) }, word)
        List {
            rows(mine)
            rows(builtIn)
            if mine.isEmpty, builtIn.isEmpty {
                Section { Button("“\(word)” ekle") { add(word) } }
            }
            Section {
                HStack(spacing: Space.medium) {
                    TextField(text: $typed, prompt: Text("Yeni kategori").quiet()) { Text("Yeni kategori") }
                        .submitLabel(.done)
                        .onSubmit { add(typed) }
                        .onChange(of: typed) {
                            let kept = typed.cut(to: TextLimit.short)
                            if kept != typed { typed = kept }
                        }
                        .frame(minHeight: 44)
                        .accessibilityLabel(Text("Yeni kategori"))
                    if !typed.withoutEdges.isEmpty {
                        Button("Ekle") { add(typed) }.buttonStyle(.borderless).frame(minHeight: 44)
                    }
                }
            }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Ara")
        .navigationTitle("Kategori")
        .navigationBarTitleDisplayMode(.inline)
        .ready(.categories)
    }

    /// Those whose name holds this word; all of them without a word.
    nonisolated static func found(_ categories: [TransactionCategory], _ word: String) -> [TransactionCategory] {
        word.isEmpty ? categories : categories.filter { $0.label.localizedStandardContains(word) }
    }

    @ViewBuilder private func rows(_ categories: [TransactionCategory]) -> some View {
        if !categories.isEmpty {
            Section {
                ForEach(categories) { category in
                    let isChosen = category == chosen
                    Button { choose(category) } label: {
                        HStack {
                            Text(verbatim: category.label).foregroundStyle(Color.primary)
                            Spacer()
                            if isChosen { Image(systemName: "checkmark").foregroundStyle(Palette.gol).fontWeight(.semibold) }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
    }

    private func add(_ word: String) {
        guard !word.withoutEdges.isEmpty else { return }
        choose(TransactionCategory(typed: word, for: kind, label: \.label))
    }
}
