import MoneyCore
import SwiftUI
import UniformTypeIdentifiers

/// "Yedeği yükle": what a restore would do. Nothing is written before "Yükle" (FR-BAK-002).
struct RestoreSheet: View {
    private let fileName: String
    private let summary: RestoreSummary
    private let onRestored: @MainActor (RestoreSummary) -> Void
    @State private var plan: RestorePlan
    @State private var failure: AppModel.SaveProblem?
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    init(_ plan: RestorePlan, fileName: String, language: Language, onRestored: @escaping @MainActor (RestoreSummary) -> Void = { _ in }) {
        self.fileName = RestoreSheet.shortName(fileName)
        summary = RestoreSummary(plan, language: language)
        self.onRestored = onRestored
        _plan = State(initialValue: plan)
    }

    /// The file's name without its ending: at the largest text a line would break inside ".json".
    nonisolated static func shortName(_ fileName: String) -> String {
        fileName.lowercased().hasSuffix(".json") ? String(fileName.dropLast(5)) : fileName
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Space.tight) {
                        Text(verbatim: fileName)
                        Text("\(summary.total) kayıt").quiet().font(.subheadline)
                    }
                    if summary.isEmpty { Text("Bu yedekteki her şey sende zaten var.") }
                }
                if !summary.isEmpty {
                    counts
                    if !summary.records.isEmpty { records }
                    if !summary.settings.isEmpty { settings }
                }
                if summary.repairs > 0 {
                    Section {
                        Text("Yedekteki \(summary.repairs) alan okunamadı; yerine sıfır, boş ya da bugünün tarihi gelebilir. Yükledikten sonra kayıtlarını kontrol et.")
                    } header: {
                        Text("Onarılanlar").quiet()
                    }
                }
            }
            .navigationTitle("Yedeği yükle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(summary.isEmpty ? "Kapat" : "Vazgeç") { dismiss() }
                }
                if !summary.isEmpty {
                    ToolbarItem(placement: .confirmationAction) {
                        ConfirmButton("Yükle", action: restore).disabled(plan.changesNothing)
                    }
                }
            }
            .saveProblemAlert($failure)
        }
    }

    private var counts: some View {
        Section {
            CountRow(name: Text("Eklenecek"), count: summary.added)
            CountRow(name: Text("Değişecek"), count: summary.replaced)
            CountRow(name: Text("Aynı kalacak"), count: summary.unchanged)
        } header: {
            Text("Ne olacak?").quiet()
        } footer: {
            VStack(alignment: .leading, spacing: Space.tight) {
                Text("Sende olup yedekte olmayan kayıtlar silinmez.").quiet()
                // With a file that can't be read there is nothing to back up.
                if model.loadProblem == nil { Text("Bu geri alınamaz. Önce yedek alabilirsin.").quiet() }
            }
        }
    }

    private var records: some View {
        Section {
            ForEach(Array(summary.records.enumerated()), id: \.offset) { ChangeRow(line: $0.element) }
            if summary.more > 0 { Text("ve \(summary.more) kayıt daha").quiet() }
        } header: {
            Text("Değişecek kayıtlar").quiet()
        }
    }

    private var settings: some View {
        Section {
            Toggle("Bunları da yükle", isOn: $plan.includesSettings)
            ForEach(summary.settings) { ChangeRow(line: $0, isLeftOut: !plan.includesSettings) }
        } header: {
            Text("Değişecek ayarlar").quiet()
        }
    }

    private func restore() {
        let hadUnreadableFile = model.loadProblem != nil
        if model.restore(plan) {
            onRestored(summary)
            dismiss()
        } else if hadUnreadableFile, model.loadProblem == nil {
            // The damaged file is aside, but the backup couldn't be written. The page under this sheet is gone
            // now, and the sheet with it, so the alert over the tabs says why.
            dismiss()
        } else {
            failure = model.takeSaveProblem()
        }
    }
}

/// "Değişecek 3". VoiceOver says "Değişecek, 3 kayıt".
private struct CountRow: View {
    let name: Text
    let count: Int
    @Environment(AppModel.self) private var model

    var body: some View {
        AmountRow(name, NumberFormat(language: model.language).whole(Decimal(count)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(name)
            .accessibilityValue(Text("\(count) kayıt"))
    }
}

/// A record or a setting with what it is now and what the backup has.
private struct ChangeRow: View {
    let line: RestoreSummary.Line
    var isLeftOut = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.tight))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Space.medium))
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(verbatim: line.name)
            if let day = line.day { Text(verbatim: day).quiet().font(.footnote) }
            layout {
                Text("Şimdi \(line.now)").quiet().accessibilityLabel(Text("Şimdi \(line.now.spoken)"))
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                Text("Yedekte \(line.backup)").fontWeight(isLeftOut ? .regular : .semibold)
                    .accessibilityLabel(Text("Yedekte \(line.backup.spoken)"))
            }
            .font(.subheadline)
            .monospacedDigit()
            if line.more > 0 { Text("ve \(line.more) fark daha").quiet().font(.footnote) }
        }
        .foregroundStyle(isLeftOut ? Palette.ikincil : Color.primary)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Lets the person pick a backup, shows what it would do, and restores it (FR-BAK-002).
    ///
    /// Put it on the button that turns `isPicking` on.
    /// - Parameter onRestored: called after the restore is on the disk, with what it did.
    func restoresBackup(isPicking: Binding<Bool>, onRestored: @escaping @MainActor (RestoreSummary) -> Void = { _ in }) -> some View {
        modifier(RestoresBackup(isPicking: isPicking, onRestored: onRestored))
    }
}

private struct RestoresBackup: ViewModifier {
    private struct Opened: Identifiable {
        let id = UUID()
        let plan: RestorePlan
        let fileName: String
    }

    @Binding var isPicking: Bool
    let onRestored: @MainActor (RestoreSummary) -> Void
    @State private var opened: Opened?
    @State private var problem: AppModel.RestoreProblem?
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content
            // Plain text too: a file that was sent through another app may have lost its type. What is in it decides.
            .fileImporter(isPresented: $isPicking, allowedContentTypes: [.json, .plainText]) { open($0) }
            .sheet(item: $opened) { RestoreSheet($0.plan, fileName: $0.fileName, language: model.language, onRestored: onRestored) }
            .alert("Yedek açılamadı", isPresented: Binding { problem != nil } set: { if !$0 { problem = nil } }, presenting: problem) { _ in
                Button("Tamam", role: .cancel) {}
            } message: {
                Text($0.text)
            }
    }

    private func open(_ picked: Result<URL, any Error>) {
        do throws(AppModel.RestoreProblem) {
            switch picked {
            case .success(let file): opened = Opened(plan: try model.restorePlan(from: file), fileName: file.lastPathComponent)
            case .failure(let error): throw .unreadable(error.localizedDescription)
            }
        } catch {
            problem = error
        }
    }
}

#if DEBUG
extension RestorePlan {
    /// A backup that adds, changes and keeps some records of the sample, for the picture of the preview.
    static func example(today: Day) -> RestorePlan? {
        let here = Ledger.sample(today: today)
        var mine = here, theirs = here
        mine.transactions.removeFirst(12)
        for i in theirs.transactions.indices.suffix(3) { theirs.transactions[i].amount += 400 }
        theirs.settings.dollarRate = 412 / Decimal(10)
        return (try? Backup.read(Backup.write(theirs), today: today)).map { RestorePlan($0, into: mine) }
    }
}
#endif
