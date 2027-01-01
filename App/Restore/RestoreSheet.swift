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
    @State private var asks = false
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    init(_ plan: RestorePlan, fileName: String, language: Language, onRestored: @escaping @MainActor (RestoreSummary) -> Void = { _ in }) {
        self.fileName = fileName
        summary = RestoreSummary(plan, language: language)
        self.onRestored = onRestored
        _plan = State(initialValue: plan)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Space.tight) {
                        // Without ".json": it says nothing, and in large text it broke in the middle.
                        Text(verbatim: (fileName as NSString).deletingPathExtension)
                        Text("\(summary.total) kayıt").quiet().font(.subheadline)
                    }
                    if summary.isEmpty { Text("Bu yedekteki her şey sende zaten var.") }
                }
                if !summary.isEmpty {
                    counts
                    moneyInHand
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
                        Button("Yükle") { if replacesSomething { asks = true } else { restore() } }
                            .disabled(plan.changesNothing)
                            .confirmationDialog("Kayıtlarının üzerine yazılsın mı?", isPresented: $asks, titleVisibility: .visible) {
                                Button("Yedeği yükle", role: .destructive, action: restore)
                                Button("Vazgeç", role: .cancel) {}
                            } message: {
                                if summary.replaced > 0 {
                                    Text("\(summary.replaced) kayıt yedektekiyle değişir. Bu geri alınamaz.")
                                } else {
                                    Text("Ayarların yedektekiyle değişir. Bu geri alınamaz.")
                                }
                            }
                    }
                }
            }
            .saveProblemAlert($failure)
        }
    }

    /// Records that are only added take nothing away, so then nothing is asked (ADR-0025).
    private var replacesSomething: Bool { summary.replaced > 0 || (plan.includesSettings && !summary.settings.isEmpty) }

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
                // While the records can't be read there is nothing to back up.
                if model.loadProblem == nil { Text("Bu geri alınamaz. Önce yedek alabilirsin.").quiet() }
            }
        }
    }

    /// Records from the file count in it too, so it can change without any setting (FR-CSH-003).
    @ViewBuilder private var moneyInHand: some View {
        let cash = plan.cashInHand(today: model.today), format = NumberFormat(language: model.language)
        if cash.now != cash.after {
            Section {
                AmountRow(Text("Şimdi"), cash.now.map(format.lira) ?? String(localized: "Yok"))
                AmountRow(Text("Yükledikten sonra"), cash.after.map(format.lira) ?? String(localized: "Özet'te sorulur"))
            } header: {
                Text("Eldeki para").quiet()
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
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(verbatim: line.name)
            if let day = line.day { Text(verbatim: day).quiet().font(.footnote) }
            // Beside each other only when both fit in one line: "Yedekte 14.700,00 TL" broke after its first word.
            ViewThatFits(in: .horizontal) {
                if !typeSize.isAccessibilitySize {
                    HStack(alignment: .firstTextBaseline, spacing: Space.medium) {
                        now
                        Spacer(minLength: 0)
                        backup
                    }
                }
                VStack(alignment: .leading, spacing: Space.tight) {
                    now
                    backup
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.subheadline)
            .monospacedDigit()
            if line.moreFields > 0 { Text("ve \(line.moreFields) alan daha").quiet().font(.footnote) }
        }
        .foregroundStyle(isLeftOut ? Palette.ikincil : Color.primary)
        .accessibilityElement(children: .combine)
    }

    private var now: some View {
        Text("Şimdi \(line.now)").quiet().accessibilityLabel(Text("Şimdi \(line.now.spoken)"))
    }

    private var backup: some View {
        Text("Yedekte \(line.backup)").fontWeight(isLeftOut ? .regular : .semibold)
            .accessibilityLabel(Text("Yedekte \(line.backup.spoken)"))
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
    /// The sheet, first with the skeleton and then with the plan. The same id, so that it stays the same sheet.
    private struct Opened: Identifiable {
        var id = UUID()
        var plan: RestorePlan?
        let fileName: String
    }

    @Binding var isPicking: Bool
    let onRestored: @MainActor (RestoreSummary) -> Void
    @State private var opened: Opened?
    @State private var problem: AppModel.RestoreProblem?
    /// Waits for the sheet to go: an alert can't open while it does.
    @State private var problemAfterSheet: AppModel.RestoreProblem?
    /// The file that is being read. Nil once it is read or the person gave up.
    @State private var reading: UUID?
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        content
            // Plain text too: a file that was sent through another app may have lost its type. What is in it decides.
            .fileImporter(isPresented: $isPicking, allowedContentTypes: [.json, .plainText]) { open($0) }
            .sheet(item: $opened, onDismiss: closed) { opened in
                if let plan = opened.plan {
                    RestoreSheet(plan, fileName: opened.fileName, language: model.language, onRestored: onRestored)
                } else {
                    ReadingPage()
                }
            }
            .alert("Yedek açılamadı", isPresented: Binding { problem != nil } set: { if !$0 { problem = nil } }, presenting: problem) { _ in
                Button("Tamam", role: .cancel) {}
            } message: {
                Text($0.text)
            }
    }

    private func open(_ picked: Result<URL, any Error>) {
        switch picked {
        case .success(let file): Task { await read(file) }
        case .failure(let error): problem = .unreadable(error.localizedDescription)
        }
    }

    /// Reads away from the screen, so that a large file or one from iCloud doesn't freeze it. The sheet opens as soon
    /// as the file is read, or with the skeleton when that takes long enough to notice.
    private func read(_ file: URL) async {
        let page = Opened(fileName: file.lastPathComponent)
        reading = page.id
        let skeleton = Task {
            try await Task.sleep(for: Skeleton.delay)
            if reading == page.id { opened = page }
        }
        let result = await BackupFile.read(file, today: model.today)
        skeleton.cancel()
        // Given up, or another file was picked.
        guard reading == page.id else { return }
        reading = nil
        switch result {
        case .success(let backup):
            opened = Opened(id: page.id, plan: RestorePlan(backup, into: model.ledger), fileName: page.fileName)
        case .failure(let error):
            if opened == nil { problem = error } else {
                problemAfterSheet = error
                opened = nil
            }
        }
    }

    private func closed() {
        reading = nil
        problem = problemAfterSheet
        problemAfterSheet = nil
    }
}

/// Reads a backup away from the main thread. Nothing is written.
enum BackupFile {
    static func read(_ file: URL, today: Day) async -> Result<Backup, AppModel.RestoreProblem> {
        await Task.detached(priority: .userInitiated) { () -> Result<Backup, AppModel.RestoreProblem> in
            // A file from the Files app is readable only between these two calls.
            let isScoped = file.startAccessingSecurityScopedResource()
            defer { if isScoped { file.stopAccessingSecurityScopedResource() } }
            let data: Data
            do { data = try Data(contentsOf: file) } catch { return .failure(.unreadable(error.localizedDescription)) }
            do throws(BackupProblem) {
                return .success(try Backup.read(data, today: today))
            } catch {
                return .failure(error == .unknownVersion ? .unknownVersion : .notABackup)
            }
        }.value
    }
}

/// The restore's page while its file is still being read.
private struct ReadingPage: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List { SkeletonRows(count: 4) }
                .skeleton("Yedek okunuyor")
                .navigationTitle("Yedeği yükle")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } } }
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
