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
    @FocusState private var isTyping: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        List {
            Section {
                // A plus and the colour of a button, like the rows that add something elsewhere.
                HStack(spacing: Space.medium) {
                    if !typeSize.isAccessibilitySize {
                        Image(systemName: "plus").foregroundStyle(Palette.gol).fontWeight(.semibold).accessibilityHidden(true)
                    }
                    TextField(text: $typed, prompt: Text("Yeni kategori").foregroundStyle(Palette.gol)) { Text("Yeni kategori") }
                        .focused($isTyping)
                        .submitLabel(.done)
                        .onSubmit(add)
                        .frame(minHeight: 44)
                        .accessibilityLabel(Text("Yeni kategori"))
                    if !typed.withoutEdges.isEmpty {
                        Button(action: add) { Text("Ekle").isTallEnoughToTap() }.buttonStyle(.borderless)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { isTyping = true }
            }
            rows(own)
            rows(kind.builtInCategories.map { TransactionCategory($0) })
            if isUnknown {
                Section {
                    Button("“\(search.withoutEdges)” kategorisini ekle") { choose(TransactionCategory(typed: search, for: kind, label: \.label)) }
                } header: {
                    Text("Böyle bir kategori yok").quiet()
                }
            }
        }
        // Short, because the field doesn't grow in width: "Kategori ara" touched its end at the largest text on an SE.
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Ara"))
        .navigationTitle("Kategori")
        .navigationBarTitleDisplayMode(.inline)
        .ready(.categories)
    }

    /// The search found nothing. Then the word itself is offered, so that nobody types it twice.
    private var isUnknown: Bool {
        !search.withoutEdges.isEmpty && !(own + kind.builtInCategories.map { TransactionCategory($0) }).contains { matches($0) }
    }

    private func matches(_ category: TransactionCategory) -> Bool { category.label.localizedStandardContains(search.withoutEdges) }

    @ViewBuilder private func rows(_ categories: [TransactionCategory]) -> some View {
        let found = search.withoutEdges.isEmpty ? categories : categories.filter { matches($0) }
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
