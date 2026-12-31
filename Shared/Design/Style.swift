import SwiftUI

// What several screens share. The rules are in docs/design/README.md. No texts here: callers bring them.

/// Distances in points.
enum Space {
    static let tight: CGFloat = 4
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let standard: CGFloat = 16
    static let large: CGFloat = 24
}

extension Font {
    /// The one number a screen is about.
    static var figure: Font { .largeTitle.bold().monospacedDigit() }
    /// One of a few numbers of equal weight.
    static var figureSmall: Font { .title2.bold().monospacedDigit() }
}

extension Text {
    /// Secondary text. iOS's own secondary colour is too light on white (check-contrast.mjs).
    func quiet() -> Text { foregroundStyle(Palette.ikincil) }
}

extension String {
    /// A finished amount as VoiceOver should say it: "70.100 lira", "7,50 dolar".
    var spoken: String { replacingOccurrences(of: " TL", with: " lira").replacingOccurrences(of: " USD", with: " dolar") }
    /// A finished amount inside a sentence: the line never breaks between the number and its unit.
    var unbroken: String { replacingOccurrences(of: " TL", with: "\u{00A0}TL") }
}

extension DynamicTypeSize {
    /// From here on a name and its amount stand under each other. Two steps before the accessibility sizes: a
    /// long amount leaves so little beside it there that names break inside a word.
    var stacksRows: Bool { self >= .xxLarge }
}

/// A name and its amount. With large text (`stacksRows`) the amount goes under the name.
/// VoiceOver reads it as one sentence.
struct AmountRow: View {
    private let name: Text
    private let amount: String
    private let note: Text?
    private let spokenNote: Text?
    private let dot: Color?
    private let tone: Color
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var dotSize: CGFloat = 10

    /// - Parameters:
    ///   - amount: finished text from MoneyCore, with its unit.
    ///   - spokenNote: the same note for VoiceOver, needed when it has an amount in it: pass `amount.spoken`.
    ///   - dot: a colour that repeats what the name says, never the only sign of it.
    ///   - tone: `Palette.gelir` or `Palette.kotu` only where the amount carries its own sign.
    init(_ name: Text, _ amount: String, note: Text? = nil, spokenNote: Text? = nil, dot: Color? = nil, tone: Color = .primary) {
        self.name = name
        self.amount = amount
        self.note = note
        self.spokenNote = spokenNote
        self.dot = dot
        self.tone = tone
    }

    var body: some View {
        Group {
            if typeSize.stacksRows {
                // The amount right under its name: a note can be three lines here, and would push it off the screen.
                VStack(alignment: .leading, spacing: 2) {
                    title
                    figure
                    noteLine
                }
            } else {
                // The note has the whole width, under the amount as well.
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.medium) {
                        title.frame(maxWidth: .infinity, alignment: .leading)
                        // Laid out first: it may shrink, so it would otherwise shrink before the name wraps.
                        figure.layoutPriority(1)
                    }
                    noteLine
                }
            }
        }
        // Inside a button iOS centres the lines of a text that wraps.
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var title: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.small) {
            if let dot {
                Circle().fill(dot).frame(width: dotSize, height: dotSize).accessibilityHidden(true)
            }
            name
        }
    }

    @ViewBuilder private var noteLine: some View {
        if let note {
            note.quiet()
                .font(.subheadline)
                .padding(.leading, dot == nil ? 0 : dotSize + Space.small)
                .accessibilityLabel(spokenNote ?? note)
        }
    }

    private var figure: some View {
        Text(amount)
            .fontWeight(.semibold)
            .monospacedDigit()
            .foregroundStyle(tone)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel(amount.spoken)
    }
}

/// A bowl beside what it measures: a name, a note and an amount. With large text (`stacksRows`) the bowl
/// goes on top. The amount or the note must say the bowl's number, because the bowl is only a picture.
struct GaugeRow<Gauge: View>: View {
    private let name: Text
    private let amount: String
    private let note: Text?
    private let spokenNote: Text?
    private let gauge: Gauge
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 44

    init(_ name: Text, _ amount: String, note: Text? = nil, spokenNote: Text? = nil, @ViewBuilder gauge: () -> Gauge) {
        self.name = name
        self.amount = amount
        self.note = note
        self.spokenNote = spokenNote
        self.gauge = gauge()
    }

    var body: some View {
        let layout = typeSize.stacksRows
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.small))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Space.medium))
        layout {
            gauge
                .frame(width: min(size, 88), height: min(size, 88))
                .accessibilityHidden(true)
            AmountRow(name, amount, note: note, spokenNote: spokenNote)
        }
    }
}

/// The number at the top of a list screen, with its name above and a line below, and on the right whatever can be
/// done with it.
struct FigureHeader<Action: View>: View {
    private let name: Text
    private let amount: String
    private let note: Text?
    private let action: Action

    init(_ name: Text, _ amount: String, note: Text? = nil, @ViewBuilder action: () -> Action) {
        self.name = name
        self.amount = amount
        self.note = note
        self.action = action()
    }

    var body: some View {
        HStack(alignment: .top, spacing: Space.small) {
            words
            action
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            name.quiet().font(.subheadline)
            Text(amount)
                .font(.figure)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(amount.spoken)
            if let note {
                note.quiet().font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Space.tight)
        .accessibilityElement(children: .combine)
    }
}

/// Compares an amount with the largest one beside it. It has no track, because a track would say
/// "of a limit". The amount is always written next to it, so VoiceOver skips the bar.
struct CompareBar: View {
    /// From 0 to 1, where 1 is the largest amount in the group.
    let share: Double
    let color: Color

    var body: some View {
        let part = CGFloat(min(1, max(0, share)))
        GeometryReader { space in
            Capsule().fill(color).frame(width: space.size.width * part)
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

/// Says what a total leaves out.
struct MissingNote: View {
    private let text: Text

    init(_ text: Text) { self.text = text }

    var body: some View {
        Label {
            text.quiet().font(.subheadline)
        } icon: {
            Image(systemName: "exclamationmark.circle").foregroundStyle(Palette.ikincil)
        }
    }
}

/// The one main action of an empty or a problem screen. Its label stays readable on gol in dark mode,
/// where iOS would write white.
struct FilledButton: View {
    private let title: Text
    private let action: @MainActor () -> Void

    init(_ title: Text, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            title
                .fontWeight(.semibold)
                .foregroundStyle(Palette.golUstu)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(Palette.gol)
    }
}
