import MoneyCore
import SwiftUI

// What the tabs that are lists share (docs/design/README.md, docs/design/screens/states.md). Hedef is a
// lake and draws its own.

/// The first section of a list while the sample is open, in the lake's words. Draws nothing otherwise.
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
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Örnek veriler").font(.subheadline.weight(.semibold))
                        Text("Değişiklikler kaydedilmez.").quiet().font(.footnote)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    Button { model.closeSample() } label: {
                        Text("Kapat").isTallEnoughToTap()
                    }
                    .accessibilityLabel(Text("Örneği kapat"))
                }
            }
        }
    }
}

/// A tab without records: what will be here, and the one thing to do. Centred, and it scrolls when large
/// text makes it taller than the screen.
struct EmptyPage: View {
    private let title: LocalizedStringKey
    private let symbol: String
    private let text: LocalizedStringKey
    private let button: LocalizedStringKey
    private let action: @MainActor () -> Void
    @Environment(AppModel.self) private var model

    init(_ title: LocalizedStringKey, systemImage symbol: String, text: LocalizedStringKey,
         button: LocalizedStringKey, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.symbol = symbol
        self.text = text
        self.button = button
        self.action = action
    }

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: Space.standard) {
                    ContentUnavailableView {
                        Label(title, systemImage: symbol)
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

/// What every record row offers besides a tap: a swipe deletes at once and the undo bar brings it back
/// (FR-STO-004); a long press and VoiceOver offer both.
struct DeleteAndEdit: ViewModifier {
    let edit: @MainActor () -> Void
    let delete: @MainActor () -> Void

    func body(content: Content) -> some View {
        content
            .swipeActions(edge: .trailing) {
                Button("Sil", systemImage: "trash", role: .destructive) { delete() }
            }
            .contextMenu {
                Button("Düzenle", systemImage: "pencil") { edit() }
                Button("Sil", systemImage: "trash", role: .destructive) { delete() }
            }
            .accessibilityAction(named: Text("Düzenle")) { edit() }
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
