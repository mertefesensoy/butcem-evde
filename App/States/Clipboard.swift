import MoneyCore
import SwiftUI
import UniformTypeIdentifiers

/// The app's only way to the clipboard (ADR-0026).
///
/// What a person copies here is about their money, and the clipboard can be read by the next app they paste into, also
/// after this one is locked. So it stays on this iPhone (Universal Clipboard would send it to their other devices) and
/// iOS throws it away after ten minutes. The lock, the cover and the widgets offer nothing to copy.
enum Clipboard {
    static let lifetime: TimeInterval = 10 * 60

    /// Puts a text there and says so to VoiceOver. The caller shows it.
    @MainActor static func copy(_ text: String, to board: UIPasteboard = .general, now: Date = Date()) {
        board.setItems([[UTType.utf8PlainText.identifier: text]], options: options(now: now))
        AccessibilityNotification.Announcement(String(localized: "Kopyalandı")).post()
    }

    static func options(now: Date) -> [UIPasteboard.OptionsKey: Any] {
        [.localOnly: true, .expirationDate: now.addingTimeInterval(lifetime)]
    }
}

/// A row as one line of text, for a message or a note. The figures are the ones on the screen.
enum RowText {
    /// "15 Aralık 2026, Market, 11.700,00 TL, pazar"
    static func record(_ record: LedgerTransaction, language: Language) -> String {
        line(record.day.longText(in: language), record.category.label,
             NumberFormat(language: language).price(record.amount, in: .lira), record.note)
    }

    /// "Örnek Hisse A, 51.200 TL", or the value in the asset's own currency while there is no rate.
    static func holding(_ holding: Holding, language: Language) -> String {
        let format = NumberFormat(language: language), asset = holding.asset
        let value = holding.missingRate == .today
            ? format.amount(holding.ownValue, in: asset.currency)
            : format.lira(holding.value)
        return line(Ledger.Deletion.name(of: asset), value)
    }

    /// "Telefon taksiti, kalan 7.200,00 TL"
    static func debt(_ status: DebtStatus, language: Language) -> String {
        let left = NumberFormat(language: language).price(status.remainingAmount, in: .lira)
        return line(Ledger.Deletion.name(of: status.debt), status.isFinished ? String(localized: "Bitti") : String(localized: "kalan \(left)"))
    }

    private static func line(_ parts: String...) -> String { parts.filter { !$0.isEmpty }.joined(separator: ", ") }
}

/// Copies the figure beside it. The two sheets become a checkmark for a moment, and VoiceOver hears "Kopyalandı".
struct CopyButton: View {
    let text: String
    /// What is copied, for VoiceOver: "Kopyala, Ay sonucu".
    let name: Text
    @State private var copies = 0
    @State private var isDone = false

    var body: some View {
        Button {
            Clipboard.copy(text)
            copies += 1
        } label: {
            CopySymbol(isDone: isDone).foregroundStyle(Palette.gol)
                // The symbol ends where the amounts under it end, and the area to tap reaches past it.
                .padding(.trailing, -CopySymbol.reach)
        }
        // In a list a plain button would make the whole row one button.
        .buttonStyle(.borderless)
        .accessibilityLabel(Text("Kopyala, \(name)"))
        .confirmsCopy(copies, isDone: $isDone)
    }
}

/// The two sheets in an area of 44 points. They stand `reach` before its right edge at every text size, and stop
/// growing where they would leave the area: at the largest text they ran off the card. The limit is on the size itself,
/// because on the lake iOS 26 didn't keep to a limit on the text size.
struct CopySymbol: View {
    static let reach: CGFloat = Space.medium
    let isDone: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 17

    var body: some View {
        Image(systemName: isDone ? "checkmark" : "doc.on.doc")
            .font(.system(size: min(size, 28)))
            .contentTransition(reduceMotion ? .identity : .symbolEffect(.replace))
            .padding(.trailing, Self.reach)
            .frame(width: 44, height: 44, alignment: .trailing)
            .contentShape(Rectangle())
    }
}

extension View {
    /// Shows that something was copied, for as long as it takes to notice, and lets the phone tap back.
    func confirmsCopy(_ copies: Int, isDone: Binding<Bool>) -> some View {
        sensoryFeedback(.success, trigger: copies)
            .task(id: copies) {
                guard copies > 0 else { return }
                withAnimation(.easeOut(duration: 0.2)) { isDone.wrappedValue = true }
                try? await Task.sleep(for: .seconds(2))
                // A second tap starts again and ends it itself.
                if !Task.isCancelled { withAnimation(.easeOut(duration: 0.2)) { isDone.wrappedValue = false } }
            }
    }
}

/// "Kopyalandı" at the place of the undo bar, for what is copied from a menu: there is no button that could show it.
@MainActor @Observable
final class CopyNotice {
    static let shared = CopyNotice()
    private(set) var isShown = false
    @ObservationIgnored private var end: Task<Void, Never>?

    func show(for time: Duration = .seconds(2)) {
        isShown = true
        end?.cancel()
        end = Task {
            try? await Task.sleep(for: time)
            if !Task.isCancelled { isShown = false }
        }
    }
}
