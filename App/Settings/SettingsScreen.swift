import MoneyCore
import SwiftUI

/// "Ayarlar", a sheet from every tab. Changes apply at once.
struct SettingsScreen: View {
    /// A form over the settings: the sheet's own sheet, because the one below can't open another.
    @State private var form: FormRoute?
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                goals
                SoundSection()
                LockSection()
                ReminderSection()
                BackupSection()
                TableSection()
                sample
                Section {
                    Text("Kayıtların bu telefonda durur ve hiçbir sunucuya gönderilmez. Telefonunun iCloud yedeği açıksa o yedeğin içindedir.")
                    NavigationLink("Gizlilik politikası") { PrivacyPolicyPage() }
                } header: {
                    Text("Gizlilik").quiet()
                }
                if !model.isSample { EraseSection(close: { dismiss() }) }
                Section {
                    AmountRow(Text("Sürüm"), Bundle.main.versionText)
                    if let address = Support.address {
                        Link(destination: address) {
                            // The address itself too: somebody without a mail app can still read it.
                            VStack(alignment: .leading, spacing: Space.tight) {
                                Text("Destek")
                                Text(verbatim: Support.email).font(.subheadline).quiet()
                            }
                        }
                    }
                } header: {
                    Text("Hakkında").quiet()
                }
            }
            // A goal can be removed from here, and the bar of the tab below is covered.
            .showsUndoBar(offersAsset: false)
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } }
            }
            .sheet(item: $form) { FormSheet(route: $0) }
        }
    }

    private var goals: some View {
        let format = NumberFormat(language: model.language), ledger = model.ledger
        func orNone(_ amount: Decimal, _ text: String) -> String { amount > 0 ? text : String(localized: "Yok") }
        return Section {
            FigureButton(Text("Birikim hedefi"), orNone(ledger.goal.price, format.lira(ledger.goal.price))) { form = .goal(id: Goal.mainID) }
            FigureButton(Text("Varlık başına hedef"), orNone(ledger.settings.assetTarget, format.lira(ledger.settings.assetTarget))) { form = .assetGoal }
            FigureButton(Text("Dolar kuru"), orNone(ledger.settings.dollarRate, format.price(ledger.settings.dollarRate, in: .lira))) { form = .prices }
        } header: {
            Text("Hedefler ve kur").quiet()
        }
    }

    private var sample: some View {
        Section {
            if model.isSample {
                Button("Örneği kapat") {
                    model.closeSample()
                    dismiss()
                }
            } else {
                Button("Örnek verilerle gez") {
                    model.openSample()
                    dismiss()
                }
            }
        } header: {
            Text("Örnek veriler").quiet()
        } footer: {
            Text("Örnek veriler uydurmadır ve kaydedilmez.").quiet()
        }
    }
}

/// A figure that opens its form. Its name is teal, as on Yatırım: a black one looked like a plain figure.
private struct FigureButton: View {
    private let name: Text
    private let figure: String
    private let open: @MainActor () -> Void

    init(_ name: Text, _ figure: String, open: @escaping @MainActor () -> Void) {
        self.name = name
        self.figure = figure
        self.open = open
    }

    var body: some View {
        Button(action: open) { AmountRow(name.foregroundStyle(Palette.gol), figure).contentShape(Rectangle()) }
            .foregroundStyle(Color.primary)
    }
}

/// The sound of the drop (FR-LAK-005).
private struct SoundSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var device = model.device
        Section {
            Toggle("Damla sesi", isOn: $device.isDropSoundOn)
        } header: {
            Text("Ses").quiet()
        } footer: {
            Text("Hedefine para eklediğinde çalar. Sessiz modda çalmaz.").quiet()
        }
    }
}

/// The lock. Turning it on or off asks for the phone's owner first (FR-SEC-002).
private struct LockSection: View {
    @State private var biometry: String?
    @State private var needsPasscode = false
    @State private var wasRefused = false
    @State private var isAsking = false
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Toggle(isOn: Binding { model.device.isLockOn } set: { change(to: $0) }) {
                if let biometry { Text("\(biometry) ile aç") } else { Text("Parola ile aç") }
            }
            .disabled(isAsking)
            if needsPasscode { ProblemText(Text("Önce telefonuna bir parola koy.")) }
            // The switch has jumped back by itself.
            if wasRefused { ProblemText(Text("Kilit ayarı değişmedi. Yeniden dene ya da telefonunun parolasını kullan.")) }
        } header: {
            Text("Kilit").quiet()
        } footer: {
            if let biometry {
                Text("Açılışta \(biometry) istenir; olmazsa telefonunun parolası. Bu ayar açıkken araç takımlarında tutar görünmez.").quiet()
            } else {
                Text("Açılışta telefonunun parolası istenir. Bu ayar açıkken araç takımlarında tutar görünmez.").quiet()
            }
        }
        .task { biometry = DeviceOwner.biometryName }
    }

    private func change(to isOn: Bool) {
        needsPasscode = false
        wasRefused = false
        isAsking = true
        Task {
            let answer = await DeviceOwner.confirm(String(localized: "Kilit ayarını değiştirmek için."))
            isAsking = false
            switch answer {
            case .confirmed: model.device.isLockOn = isOn
            case .refused:
                wasRefused = true
                Announcement.first(String(localized: "Kilit ayarı değişmedi. Yeniden dene ya da telefonunun parolasını kullan."))
            // Without a passcode there is nothing to lock with, and nothing that keeps the lock on.
            case .noPasscode:
                if isOn {
                    needsPasscode = true
                    Announcement.first(String(localized: "Önce telefonuna bir parola koy."))
                } else {
                    model.device.isLockOn = false
                }
            }
        }
    }
}

/// Reminders of instalments. iOS is asked for permission when they are turned on (FR-NTF-001).
private struct ReminderSection: View {
    @State private var wasRefused = false
    /// Turned off in iOS's settings, perhaps long after the switch here was turned on.
    @State private var isBlocked = false
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase

    var body: some View {
        @Bindable var device = model.device
        Section {
            Toggle("Taksitleri hatırlat", isOn: Binding { model.device.areRemindersOn } set: { change(to: $0) })
            if device.areRemindersOn {
                ChoiceRow(name: "Ne zaman", selection: $device.reminderLead) {
                    ForEach(DeviceSettings.ReminderLead.allCases) { lead in
                        if lead == .sameDay { Text("Aynı gün").tag(lead) } else { Text("\(lead.days) gün önce").tag(lead) }
                    }
                }
            }
            if Reminders.needsPermission(isOn: device.areRemindersOn, isBlocked: isBlocked, wasRefused: wasRefused) {
                ProblemText(Text("Bildirimlere iOS ayarlarından izin ver."))
                Button("iOS ayarlarını aç") {
                    if let settings = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(settings) }
                }
            }
        } header: {
            Text("Hatırlatmalar").quiet()
        } footer: {
            Text("Bildirimde tutar yazmaz.").quiet()
        }
        // Again after a visit to iOS's settings.
        .task(id: phase) { if phase == .active { isBlocked = await Reminders.areBlocked() } }
    }

    private func change(to isOn: Bool) {
        wasRefused = false
        // On at once, so the switch follows the finger; back off when iOS says no.
        model.device.areRemindersOn = isOn
        guard isOn else { return }
        Task {
            let isAllowed = await Reminders.requestPermission()
            isBlocked = !isAllowed
            if !isAllowed {
                model.device.areRemindersOn = false
                wasRefused = true
                Announcement.first(String(localized: "Bildirimlere iOS ayarlarından izin ver."))
            }
        }
    }
}

/// Saving a backup and restoring one (FR-BAK-001, FR-BAK-002).
private struct BackupSection: View {
    private enum Done: Equatable {
        case saved
        case restored(added: Int, replaced: Int)
    }
    /// Made when "Yedek al" is tapped, not every time the page is drawn.
    @State private var backup: BackupDocument?
    @State private var isSaving = false
    @State private var isPicking = false
    @State private var done: Done?
    @State private var hasFailed = false
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Button { save() } label: { ButtonLabel("Yedek al", systemImage: "square.and.arrow.up") }
                .disabled(model.isSample)
                .fileExporter(isPresented: $isSaving, document: backup, contentType: .json, defaultFilename: model.backupFileName) { saved($0) }
                .alert("Yedek kaydedilemedi", isPresented: $hasFailed) {
                    Button("Tamam", role: .cancel) {}
                } message: {
                    Text("Dosya yazılamadı. Başka bir yer seçip yeniden dene.")
                }
            if done == .saved { Text("Yedek kaydedildi.").quiet() }
            Button { isPicking = true } label: { ButtonLabel("Yedek yükle", systemImage: "square.and.arrow.down") }
                .disabled(model.isSample)
                .restoresBackup(isPicking: $isPicking) { say(.restored(added: $0.added, replaced: $0.replaced)) }
            if case .restored(let added, let replaced) = done { Text("\(added) kayıt eklendi, \(replaced) kayıt değişti.").quiet() }
        } header: {
            Text("Yedek").quiet()
        } footer: {
            if model.isSample {
                Text("Örnek açıkken yedek alınmaz ve yüklenmez.").quiet()
            } else {
                Text("Yedek, bütün kayıtlarını içeren bir dosyadır. Şifreli değildir; dosyayı alan herkes okuyabilir. Web uygulamasından aldığın yedek de açılır.").quiet()
            }
        }
    }

    private func save() {
        done = nil
        backup = model.backup
        isSaving = backup != nil
    }

    private func saved(_ result: Result<URL, any Error>) {
        switch result {
        case .success: say(.saved)
        case .failure(let error as CocoaError) where error.code == .userCancelled: break
        case .failure: hasFailed = true
        }
    }

    private func say(_ what: Done) {
        done = what
        let message = switch what {
        case .saved: String(localized: "Yedek kaydedildi.")
        case .restored(let added, let replaced): String(localized: "\(added) kayıt eklendi, \(replaced) kayıt değişti.")
        }
        AccessibilityNotification.Announcement(message).post()
    }
}

/// A symbol and a word. A list draws its own `Label` the same whether the button works or not. In large text there is only
/// the word, as in `SymbolRow`: its second line went under the symbol.
struct ButtonLabel: View {
    private let title: LocalizedStringKey
    private let systemImage: String
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ title: LocalizedStringKey, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            word
        } else {
            Label { word } icon: { Image(systemName: systemImage).foregroundStyle(isEnabled ? Palette.gol : Palette.ikincil) }
        }
    }

    private var word: some View {
        Text(title).foregroundStyle(isEnabled ? Color.primary : Palette.ikincil).multilineTextAlignment(.leading)
    }
}

/// The only deletion without undo, so the only one that asks.
private struct EraseSection: View {
    let close: @MainActor () -> Void
    @State private var asks = false
    @State private var failure: AppModel.SaveProblem?
    @Environment(AppModel.self) private var model

    var body: some View {
        Section {
            Button(role: .destructive) { asks = true } label: {
                Text("Bütün verilerimi sil").foregroundStyle(Palette.kotu).frame(maxWidth: .infinity)
            }
            .confirmationDialog("Bütün verilerin silinsin mi?", isPresented: $asks, titleVisibility: .visible) {
                Button("Hepsini sil", role: .destructive) {
                    if model.eraseEverything() { close() } else { failure = model.takeSaveProblem() }
                }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Bu geri alınamaz. Yedeğin yoksa önce yedek al.")
            }
            .saveProblemAlert($failure)
        }
    }
}

/// Why a switch didn't stay on.
private struct ProblemText: View {
    private let text: Text

    init(_ text: Text) { self.text = text }

    var body: some View {
        // Not a `Label`: in a list its second line went under the symbol.
        HStack(alignment: .firstTextBaseline, spacing: Space.small) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            text
        }
            .font(.subheadline)
            .foregroundStyle(Palette.kotu)
    }
}

private extension Bundle {
    /// "1.0 (1)".
    var versionText: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "", build = infoDictionary?["CFBundleVersion"] as? String ?? ""
        return "\(version) (\(build))"
    }
}
