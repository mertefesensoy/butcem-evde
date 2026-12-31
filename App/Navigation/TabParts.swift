import MoneyCore
import SwiftUI

// What the tabs that are lists share (docs/design/README.md, docs/design/screens/states.md). Hedef is a
// lake and draws its own.

/// The first line of a list while the sample is open, as on the goal's lake. A line and not a card: it says what the
/// page is, and the page itself comes first. Draws nothing otherwise.
struct SampleNotice: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if model.isSample && !LaunchOptions.current.plain {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.small))
                : AnyLayout(HStackLayout(spacing: Space.medium))
            Section {
                layout {
                    Text("Örnek veriler, kaydedilmez").quiet()
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button { model.closeSample() } label: {
                        Text("Kapat").font(.subheadline.weight(.semibold)).isTallEnoughToTap()
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text("Örneği kapat"))
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: Space.standard, bottom: 0, trailing: Space.standard))
            }
        }
    }
}

/// A tab without records: what will be here, and the one thing to do. Centred, and it scrolls when large
/// text makes it taller than the screen.
struct EmptyPage: View {
    private let title: LocalizedStringKey
    private let scene: SceneImage.Place
    private let text: LocalizedStringKey
    private let button: LocalizedStringKey
    private let action: @MainActor () -> Void
    @Environment(AppModel.self) private var model

    init(_ title: LocalizedStringKey, scene: SceneImage.Place, text: LocalizedStringKey,
         button: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.scene = scene
        self.text = text
        self.button = button
        self.action = action
    }

    /// Hedef still asks for a symbol (App/Goal). It gets its scene here until it asks for one itself.
    init(_ title: LocalizedStringKey, systemImage _: String, text: LocalizedStringKey,
         button: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.init(title, scene: .bowl, text: text, button: button, action: action)
    }

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: Space.standard) {
                    ContentUnavailableView {
                        Label { Text(title) } icon: { SceneImage(scene) }
                    } description: {
                        Text(text).quiet()
                    } actions: {
                        FilledButton(Text(button), action: action)
                    }
                    // Someone deleted everything in the sample: the way out must stay.
                    if model.isSample {
                        Button { model.closeSample() } label: { Text("Örneği kapat").isTallEnoughToTap() }
                    }
                }
                .padding(.vertical, Space.standard)
                .frame(maxWidth: .infinity, minHeight: space.size.height)
            }
        }
        .background(Color(.systemGroupedBackground))
    }
}

/// What every record row offers besides a tap: a swipe asks and deletes (ADR-0025), and the undo bar brings it back
/// (FR-STO-004); a long press and VoiceOver offer both, and whatever can be copied from the row.
struct DeleteAndEdit: ViewModifier {
    let edit: @MainActor () -> Void
    let question: DeleteQuestion
    /// What "Kopyala" puts on the clipboard, or nil for no such button.
    let copy: String?
    let delete: @MainActor () -> Void
    @State private var asks = false
    @State private var copies = 0

    init(edit: @escaping @MainActor () -> Void, question: DeleteQuestion = .unnamed, copy: String? = nil,
         delete: @escaping @MainActor () -> Void) {
        self.edit = edit
        self.question = question
        self.copy = copy
        self.delete = delete
    }

    func body(content: Content) -> some View {
        content
            .swipeActions(edge: .trailing) {
                // Without the destructive role: with it iOS takes the row away before the question is answered.
                Button("Sil", systemImage: "trash") { asks = true }.tint(.red)
            }
            .contextMenu {
                Button("Düzenle", systemImage: "pencil") { edit() }
                if copy != nil { Button("Kopyala", systemImage: "doc.on.doc", action: copyRow) }
                Button("Sil", systemImage: "trash", role: .destructive) { asks = true }
            }
            .accessibilityAction(named: Text("Düzenle")) { edit() }
            .accessibilityActions { if copy != nil { Button("Kopyala", action: copyRow) } }
            .asks(question, isPresented: $asks) { delete() }
            .sensoryFeedback(.success, trigger: copies)
    }

    private func copyRow() {
        guard let copy else { return }
        Clipboard.copy(copy)
        copies += 1
        CopyNotice.shared.show()
    }
}

extension View {
    /// For the label of a button that is only text (NFR-A11Y-003). A frame around the button itself adds empty
    /// space, and only the words can be tapped.
    func isTallEnoughToTap() -> some View { frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()) }

    /// "Ayarlar" leading, and a plus trailing that says what it adds.
    func tabToolbar(add title: LocalizedStringKey, action: @escaping @MainActor () -> Void) -> some View {
        modifier(TabToolbar(title: title, action: action))
    }
}

private struct TabToolbar: ViewModifier {
    let title: LocalizedStringKey
    let action: @MainActor () -> Void
    @Environment(\.openForm) private var openForm

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Ayarlar", systemImage: "gearshape") { openForm(.settings) }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(title, systemImage: "plus", action: action)
            }
        }
    }
}

extension Palette {
    /// For an amount written with its sign: a gain, a loss, or neither. The limit is what rounds to 0.
    static func tone(_ amount: Decimal) -> Color {
        if amount.magnitude < Decimal(5) / 10 { return .primary }
        return amount > 0 ? gelir : kotu
    }
}
