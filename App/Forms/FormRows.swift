import MoneyCore
import SwiftUI

// The rows every form is made of. At accessibility text sizes the field goes under its name.

/// A number with the value the app understood under it, from the first digit on (FR-NUM-003).
struct NumberRow: View {
    let name: Text
    @Binding var number: NumberField
    let field: FormField
    /// Lira or dollars for money, nil for a quantity.
    var unit: Currency?
    var prompt = Text(verbatim: "0")
    /// A quiet line under the name.
    var note: Text?
    var keyboard = UIKeyboardType.decimalPad
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var isFocused: Bool
    @ScaledMetric(relativeTo: .body) private var line: CGFloat = 22

    /// The empty strip under the digits, inside the 44 pt that can be tapped. The value moves up into it, so
    /// that a row without one has no hole at its bottom. Not a message, which is wide.
    private func strip(under reading: Reading) -> CGFloat {
        guard typeSize <= .xLarge else { return 0 }
        return switch reading {
        case .nothing, .understood: max(0, (44 - line) / 2)
        case .unclear, .wrong: 0
        }
    }

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        let reading = Reading(number, unit: unit, problem: focus.reason(for: field), format: NumberFormat(language: model.language))
        // Beside a note the value stands under the digits, on the note's own line. A message needs the whole width.
        let isBesideNote = note != nil && !isLarge && reading.isShort
        VStack(alignment: .leading, spacing: 0) {
            FieldLayout {
                VStack(alignment: .leading, spacing: 2) {
                    // VoiceOver reads the name as the field's label.
                    name.accessibilityHidden(true)
                    if let note { note.quiet().font(.footnote) }
                }
                .layoutPriority(1)
                VStack(spacing: 0) {
                    TextField(text: $number.text, prompt: prompt.quiet()) { name }
                        .keyboardType(keyboard)
                        .monospacedDigit()
                        .multilineTextAlignment(isLarge ? .leading : .trailing)
                        .takesFocus(field, $isFocused)
                        .frame(minWidth: 110, minHeight: 44)
                        // With a prompt of its own, iOS 27 doesn't hand the label above to VoiceOver.
                        .accessibilityLabel(name)
                        // An empty text as the value would hide the hint from VoiceOver: "İsteğe bağlı".
                        .accessibilityValue(number.text.isEmpty ? prompt : reading.spoken(after: number.text))
                    if isBesideNote { ReadingLine(reading: reading).padding(.top, 2 - strip(under: reading)) }
                }
            }
            // In large text an empty line is a hole, and with the first digit the page moves up anyway (`FormPage`).
            if !isBesideNote, reading != .nothing || !isLarge {
                ReadingLine(reading: reading, alignment: isLarge ? .leading : .trailing)
                    .padding(.top, note == nil ? -strip(under: reading) : 0)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onChange(of: number.text) { focus.edited(field) }
        .onChange(of: isFocused) { focus.keyboard(isAt: field, isFocused) }
        .id(field)
    }
}

/// A line of text such as a name or a note.
struct TextRow: View {
    let name: LocalizedStringKey
    @Binding var text: String
    let field: FormField
    var prompt: LocalizedStringKey?
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var isFocused: Bool

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: Space.tight) {
            FieldLayout {
                Text(name).accessibilityHidden(true).layoutPriority(1)
                // Without any prompt the field would show its name a second time.
                TextField(text: $text, prompt: prompt.map { Text($0).quiet() } ?? Text(verbatim: " ")) { Text(name) }
                    .multilineTextAlignment(isLarge ? .leading : .trailing)
                    .submitLabel(.done)
                    .takesFocus(field, $isFocused)
                    .frame(minWidth: 110, minHeight: 44)
                    .accessibilityLabel(Text(name))
            }
            if let reason = focus.reason(for: field) {
                FieldMessage(reason.text(NumberFormat(language: model.language)))
                    .frame(maxWidth: .infinity, alignment: isLarge ? .leading : .trailing)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onChange(of: text) { focus.edited(field) }
        .onChange(of: isFocused) { focus.keyboard(isAt: field, isFocused) }
        .id(field)
    }
}

/// One of a few choices, in iOS's own menu. iOS insets a menu's label by some 12 points, so under its name the choice
/// stood right of every other text; there the row takes the inset away again. Beside its name the menu ends where the
/// other values do. It has the same parts at every text size, like
/// the other rows: with a layout of its own at the largest sizes, the audit doubted its texts (run 52946926683).
struct ChoiceRow<Value: Hashable, Choices: View>: View {
    let name: LocalizedStringKey
    @Binding var selection: Value
    var showsName = true
    @ViewBuilder let choices: Choices
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        FieldLayout(alignment: .center) {
            if showsName {
                // Not hidden from VoiceOver, unlike the name of a text field: a field's element covers its whole row, a
                // menu's only the choice, and then the name is a text that nothing speaks for (run 52962035795).
                Text(name).frame(maxWidth: isLarge ? nil : .infinity, alignment: .leading)
            }
            Picker(name, selection: $selection) { choices }
                .pickerStyle(.menu)
                .labelsHidden()
                .padding(.leading, isLarge ? -Space.medium : 0)
        }
        .frame(minHeight: 44)
    }
}

/// A calendar day, up to the latest one that its record may get (FR-CAL-003).
struct DayRow: View {
    let name: LocalizedStringKey
    @Binding var day: Day
    /// From the draft, never worked out here: only the draft knows whether its record exists already.
    let latest: Day
    @Environment(AppModel.self) private var model
    @Environment(FormFocus.self) private var focus
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: Space.tight) {
            // The button around a date has no baseline to stand on.
            FieldLayout(alignment: .center) {
                // Not hidden from VoiceOver, unlike the other names: iOS calls its button "Tarih Seçici" and nothing else.
                Text(name).frame(maxWidth: isLarge ? nil : .infinity, alignment: .leading)
                // A calendar shows a day outside its range as another one and doesn't say so. So the range always
                // reaches the day that is there, and "Kaydet" refuses one that is too late.
                DatePicker(selection: Binding { day.date() } set: { day = Day($0) }, in: ...max(latest, day).date(),
                           displayedComponents: .date) { Text(name) }
                    .labelsHidden()
                    // A day is a Gregorian day here, whatever calendar the phone shows (FR-CAL-001).
                    .environment(\.calendar, DayRow.calendar)
            }
            .frame(minHeight: 44)
            if let reason = focus.reason(for: .day) {
                FieldMessage(reason.text(NumberFormat(language: model.language)))
                    .frame(maxWidth: .infinity, alignment: isLarge ? .leading : .trailing)
            }
        }
        // Only for the message. Otherwise every new day would move the page in large text, as typing does (`FormPage`).
        .onChange(of: day) { if focus.reason(for: .day) != nil { focus.edited(.day) } }
        .id(FormField.day)
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        return calendar
    }()
}

/// A message under a field that "Kaydet" refused. The symbol says it without the colour.
struct FieldMessage: View {
    private let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Label(text, systemImage: "exclamationmark.circle")
            .labelStyle(MessageStyle())
            .font(.footnote)
            .foregroundStyle(Palette.kotu)
    }

    private struct MessageStyle: LabelStyle {
        func makeBody(configuration: Configuration) -> some View {
            HStack(alignment: .firstTextBaseline, spacing: Space.tight) {
                configuration.icon
                configuration.title
            }
        }
    }
}

/// The line under a number. At the usual text sizes it is there even when it is empty, so that nothing jumps.
struct ReadingLine: View {
    let reading: Reading
    var alignment: HorizontalAlignment = .trailing

    var body: some View {
        line
            .font(.footnote)
            .multilineTextAlignment(alignment == .center ? .center : alignment == .leading ? .leading : .trailing)
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }

    @ViewBuilder private var line: some View {
        switch reading {
        case .nothing: Text(verbatim: " ").accessibilityHidden(true)
        // VoiceOver reads it as part of the field.
        case .understood(let value):
            Text("= \(value)").quiet().monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).accessibilityHidden(true)
        case .unclear(let message): Text(message).quiet()
        case .wrong(let message): FieldMessage(message)
        }
    }
}

extension Reading {
    /// A value or nothing, not a sentence.
    var isShort: Bool {
        switch self {
        case .nothing, .understood: true
        case .unclear, .wrong: false
        }
    }

    /// The field's value for VoiceOver: what was typed, then what was understood.
    func spoken(after typed: String) -> Text {
        guard case .understood(let value) = self else { return Text(verbatim: typed) }
        return Text(verbatim: typed + ", " + String(localized: "okunan \(value.spoken)"))
    }
}

/// A name and its field side by side, or one under the other at accessibility text sizes.
struct FieldLayout<Content: View>: View {
    /// How they stand side by side.
    var alignment = VerticalAlignment.firstTextBaseline
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: Space.medium))
        layout { content }
    }
}

extension View {
    /// Gives this text field the keyboard when the form asks for it, also when its row appears only then.
    func takesFocus(_ field: FormField, _ isFocused: FocusState<Bool>.Binding) -> some View {
        modifier(TakesFocus(field: field, isFocused: isFocused))
    }
}

private struct TakesFocus: ViewModifier {
    let field: FormField
    let isFocused: FocusState<Bool>.Binding
    @Environment(FormFocus.self) private var focus

    func body(content: Content) -> some View {
        content
            .focused(isFocused)
            .task(id: focus.wanted) {
                guard focus.wanted == field else { return }
                let before = focus.current
                isFocused.wrappedValue = true
                // While the sheet is still opening, iOS 26 sometimes forgets this, and the form stood there without its
                // keypad (pictures of run 53114925250). So look again, for a good second at most.
                for _ in 0..<8 where !LaunchOptions.current.noKeyboard {
                    try? await Task.sleep(for: .milliseconds(150))
                    if Task.isCancelled { return }
                    if isFocused.wrappedValue { break }
                    // The person has gone to another field meanwhile: what they type belongs there.
                    if let now = focus.current, now != before { break }
                    isFocused.wrappedValue = true
                }
                _ = focus.take(field)
            }
    }
}
