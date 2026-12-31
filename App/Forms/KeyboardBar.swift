import SwiftUI

enum Keyboard {
    @MainActor static func close() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

/// "Önceki", "Sonraki" and "Bitti" above the keyboard, because the number pad has no key that goes on.
///
/// The app's own, in the page's lower inset. iOS has a place for it, `ToolbarItemGroup(placement: .keyboard)`, but iOS 26
/// drew nothing there when a sheet opened with the keyboard up (all pictures of run 52962035795), and iOS 27 did.
struct KeyboardBar: View {
    let fields: [FormField]
    @Environment(FormFocus.self) private var focus

    var body: some View {
        if fields.count > 1, let current = focus.current, fields.contains(current) {
            HStack(spacing: 0) {
                arrow("Önceki", systemImage: "chevron.up", by: -1)
                arrow("Sonraki", systemImage: "chevron.down", by: 1)
                Spacer(minLength: 0)
                Button { Keyboard.close() } label: {
                    Text("Bitti").fontWeight(.semibold).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, Space.standard)
            // As iOS does with its own bars: they stop growing, or nothing of the form would be left above the keyboard.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            // Not see-through, so that no row can be half read behind it. It goes on behind the keyboard's round corners.
            .background(Color(.systemGroupedBackground))
            .overlay(alignment: .top) { Divider() }
        }
    }

    private func arrow(_ title: LocalizedStringKey, systemImage: String, by step: Int) -> some View {
        let next = FormField.neighbour(of: focus.current, by: step, in: fields)
        return Button { if let next { focus.move(to: next) } } label: {
            Label(title, systemImage: systemImage).labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .disabled(next == nil)
    }
}
