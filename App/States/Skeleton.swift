import SwiftUI

// The records are one file on this iPhone, so they are nearly always there before a page could be drawn. A skeleton
// is for the rest: it comes only when the wait is long enough to notice, and it goes at once (docs/design/screens/states.md).

enum Skeleton {
    /// Shorter than this nobody sees a wait, and a skeleton would only flash.
    static let delay = Duration.milliseconds(200)
}

/// Rows of the app's lists without their words: a symbol, a name and an amount.
struct SkeletonRows: View {
    let count: Int
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 13

    var body: some View {
        ForEach(0..<count, id: \.self) { row in
            HStack(spacing: Space.medium) {
                Circle().frame(width: height * 1.7, height: height * 1.7)
                Capsule().frame(width: [92, 64, 116, 78][row % 4], height: height)
                Spacer()
                Capsule().frame(width: [84, 96, 72, 88][row % 4], height: height)
            }
            .foregroundStyle(Color(.systemFill))
            .frame(minHeight: 32)
        }
    }
}

extension View {
    /// Turns a page of grey shapes into one waiting page: it breathes slowly, not at all with Reduce Motion, can't be
    /// tapped, and VoiceOver hears only this one text.
    func skeleton(_ text: LocalizedStringKey) -> some View { modifier(Breathing(text: text)) }
}

private struct Breathing: ViewModifier {
    let text: LocalizedStringKey
    @State private var isOut = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let moves = !reduceMotion && !LaunchOptions.current.still
        content
            .opacity(isOut ? 0.5 : 1)
            .animation(moves ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : nil, value: isOut)
            .onAppear { isOut = moves }
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(text))
            .accessibilityAddTraits(.updatesFrequently)
    }
}

/// Özet before its records are there. The card has no water in it: its height would say an amount.
struct LoadingPage: View {
    @State private var isLate = LaunchOptions.current.still

    var body: some View {
        NavigationStack {
            List {
                if isLate {
                    Section { Rectangle().fill(Color(.systemFill)).frame(height: 220).listRowInsets(EdgeInsets()) }
                    Section { SkeletonRows(count: 6) }
                }
            }
            .skeleton("Kayıtların açılıyor")
            .navigationTitle("Özet")
        }
        .task {
            try? await Task.sleep(for: Skeleton.delay)
            isLate = true
        }
    }
}
