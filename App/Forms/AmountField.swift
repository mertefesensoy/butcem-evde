import MoneyCore
import SwiftUI

/// The amount of a record: the largest thing in the form, centred, with "TL" beside it at half the size.
struct AmountField: View {
    @Binding var amount: NumberField
    @ScaledMetric(relativeTo: .largeTitle) private var scaled: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var width: CGFloat = 0
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @FocusState private var isFocused: Bool

    private static let unit = Currency.lira.rawValue
    /// The digits grow by a third and no more: at the largest text they are larger than every other text even so, and
    /// more would push the categories under the keypad.
    private var largest: CGFloat { min(scaled, 75) }

    var body: some View {
        let reading = Reading(amount, unit: .lira, problem: focus.reason(for: .amount), format: NumberFormat(language: model.language))
        let fit = Fit(amount.isEmpty ? "0" : amount.text, unit: Self.unit, largest: largest, width: width)
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Fit.gap) {
                TextField(text: $amount.text, prompt: Text(verbatim: "0").quiet()) { Text("Tutar") }
                    .keyboardType(.decimalPad)
                    .font(.system(size: fit.size, weight: .bold).monospacedDigit())
                    .multilineTextAlignment(.center)
                    .takesFocus(.amount, $isFocused)
                    .frame(width: fit.fieldWidth)
                    // With a prompt of its own, iOS 27 doesn't hand the label above to VoiceOver.
                    .accessibilityLabel(Text("Tutar"))
                    .accessibilityValue(amount.text.isEmpty ? Text(verbatim: "0") : reading.spoken(after: amount.text))
                Text(verbatim: Self.unit)
                    .font(.system(size: fit.size / 2, weight: .bold))
                    // VoiceOver reads it: until there is a digit, nothing else says that the amount is in lira.
                    .quiet()
            }
            // The line keeps its height when the digits get smaller.
            .frame(maxWidth: .infinity, minHeight: largest * 1.2)
            // Until there is something to read, its line keeps its place, so that nothing jumps. In large text that place
            // is a whole category, and with the first digit the page moves up anyway (`FormPage`).
            if reading != .nothing || !typeSize.isAccessibilitySize { ReadingLine(reading: reading, alignment: .center) }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onChange(of: amount.text) { focus.edited(.amount) }
        .id(FormField.amount)
    }

    /// How large the digits can be: as asked, or smaller until the line fits, down to half. A text field
    /// can't do this by itself and still have its unit beside it.
    struct Fit {
        static let gap: CGFloat = 6
        /// Room for the cursor.
        private static let cursor: CGFloat = 6
        let size: CGFloat
        let fieldWidth: CGFloat

        @MainActor
        init(_ text: String, unit: String, largest: CGFloat, width: CGFloat) {
            func measure(_ text: String, _ size: CGFloat) -> CGFloat {
                let font = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .bold)
                return (text as NSString).size(withAttributes: [.font: font]).width
            }
            let digits = measure(text, largest), rest = measure(unit, largest / 2)
            let room = width - Fit.gap - Fit.cursor
            let share = width > 0 ? min(1, max(0.5, room / (digits + rest))) : 1
            size = largest * share
            let wanted = (digits * share).rounded(.up) + Fit.cursor
            fieldWidth = width > 0 ? max(Fit.cursor, min(wanted, width - Fit.gap - rest * share)) : wanted
        }
    }
}
