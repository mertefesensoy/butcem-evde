import Foundation
import MoneyCore
import Observation
import WidgetKit

/// What every screen shares: the ledger, the day it is, and what went wrong.
///
/// Screens read figures from `ledger` with `today`, and change records only through this type. A change is
/// on the disk before it is visible (FR-STO-001).
@MainActor @Observable
final class AppModel {
    /// The person's records, or the sample while that is open.
    var ledger: Ledger { sample ?? own }
    /// Follows the clock: at midnight, and when the app comes back.
    private(set) var today: Day
    /// Why there are no records to show. The states screen replaces the whole app then. Nil in the sample.
    var loadProblem: StorageProblem? { sample == nil ? ownProblem : nil }
    /// How many damaged fields of the person's file got a safe value while it was loaded, for an alert. Set it
    /// to 0 when the alert closes. The file as it was is kept before the next save. Always 0 in the sample.
    var repairs: Int {
        get { sample == nil ? ownRepairs : 0 }
        set { if sample == nil { ownRepairs = newValue } }
    }
    /// The last change that couldn't be saved, for an alert. Set it to nil when the alert closes.
    var saveProblem: SaveProblem?
    /// What the undo bar offers to put back. Gone after the next change.
    private(set) var lastDeletion: Ledger.Deletion?
    /// Lock, sound and reminders. They belong to this phone and are in no backup.
    let device: DeviceSettings
    /// The language of the texts, for `NumberFormat`, months and durations.
    let language: Language

    struct SaveProblem: Identifiable, Hashable {
        let id = UUID()
        let problem: StorageProblem
        let attempt: Attempt
        /// It was a deletion: the record is still there.
        var wasDeletion: Bool { attempt == .deletion }

        /// What was being done. The words of the alert depend on it.
        enum Attempt: Hashable {
            case change, deletion, restore
            /// "Boş başla", beside a damaged file.
            case startOver
        }
    }

    private var own = Ledger()
    private var sample: Ledger?
    private var ownProblem: StorageProblem?
    private var ownRepairs = 0
    @ObservationIgnored private let store: LedgerStore
    @ObservationIgnored private let clock: () -> Day
    @ObservationIgnored private let publish: @MainActor (WidgetSnapshot) -> Bool
    @ObservationIgnored private var published: WidgetSnapshot?

    /// Everything from outside is a parameter, so tests and pictures can fix it.
    /// - Parameters:
    ///   - clock: today's day. Asked again on every `refresh()`.
    ///   - publish: hands the widgets their snapshot; returns false when that failed.
    init(store: LedgerStore = LedgerStore(folder: LedgerStore.defaultFolder), defaults: UserDefaults = .standard,
         language: Language = .ofApp, showsSample: Bool = false, clock: @escaping () -> Day = { Day(Date()) },
         publish: @escaping @MainActor (WidgetSnapshot) -> Bool = AppModel.publishToWidgets) {
        self.store = store
        self.clock = clock
        self.publish = publish
        self.language = language
        device = DeviceSettings(defaults)
        today = clock()
        load()
        if showsSample { openSample() }
        device.lockChanged = { [weak self] in self?.updateWidgets() }
    }

    // MARK: Changing records

    /// Saves the ledger with this change, then shows it. Returns whether it was saved; if not, nothing has
    /// changed and `saveProblem` says why.
    @discardableResult
    func change(_ edit: (inout Ledger) -> Void) -> Bool { save(edit, as: .change) }

    @discardableResult
    func deleteTransaction(_ id: String) -> Bool { delete { $0.deleteTransaction(id) } }
    @discardableResult
    func deleteAsset(_ id: String) -> Bool { delete { $0.deleteAsset(id) } }
    @discardableResult
    func deleteDebt(_ id: String) -> Bool { delete { $0.deleteDebt(id) } }
    /// `Goal.mainID` empties the main goal; the assets in its account stay.
    @discardableResult
    func deleteGoal(_ id: String) -> Bool { delete { $0.deleteGoal(id) } }

    /// Puts the last deleted record back in its place (FR-STO-004).
    @discardableResult
    func undoDeletion() -> Bool {
        guard let deletion = lastDeletion else { return false }
        guard change({ $0.undo(deletion) }) else { return false }
        lastDeletion = nil
        return true
    }
    /// The undo bar has been there long enough.
    func forgetDeletion() { lastDeletion = nil }

    /// Deletes every record of the person. The only deletion without undo.
    @discardableResult
    func eraseEverything() -> Bool {
        guard sample == nil else { return false }
        do {
            try store.eraseEverything()
        } catch {
            saveProblem = SaveProblem(problem: error, attempt: .deletion)
            return false
        }
        show(Ledger())
        return true
    }

    private func delete(_ remove: (inout Ledger) -> Ledger.Deletion?) -> Bool {
        var deletion: Ledger.Deletion?
        guard save({ deletion = remove(&$0) }, as: .deletion) else { return false }
        if deletion != nil { lastDeletion = deletion }
        return deletion != nil
    }

    private func save(_ edit: (inout Ledger) -> Void, as attempt: SaveProblem.Attempt) -> Bool {
        var changed = ledger
        edit(&changed)
        if changed == ledger { return true }
        if sample != nil {
            sample = changed
            lastDeletion = nil
            return true
        }
        do {
            try store.save(changed)
        } catch {
            saveProblem = SaveProblem(problem: error, attempt: attempt)
            return false
        }
        show(changed)
        return true
    }

    private func show(_ saved: Ledger) {
        own = saved
        lastDeletion = nil
        updateWidgets()
    }

    // MARK: Sample

    var isSample: Bool { sample != nil }

    /// Everything can be tried in it; nothing is written, neither to the file nor to the widgets.
    func openSample() {
        sample = Ledger.sample(today: today, language: language)
        lastDeletion = nil
    }
    func closeSample() {
        sample = nil
        lastDeletion = nil
    }

    // MARK: Loading and the clock

    /// Reads the file: at launch, and for "try again".
    func load() {
        do {
            let loaded = try store.load(today: today)
            own = loaded.ledger
            ownRepairs = loaded.repairs
            ownProblem = nil
            updateWidgets()
        } catch {
            ownProblem = error
            ownRepairs = 0
        }
    }

    /// The app came back, a new day began, or the phone was unlocked. `followsSystem(_:)` calls it.
    func refresh() {
        let day = clock()
        if day != today { today = day }
        if ownProblem == .locked { load() } else { updateWidgets() }
    }

    /// The ledger's file, for sharing a damaged one as it is.
    var file: URL { store.file }

    /// Starts with an empty ledger. The damaged file is kept beside it, never deleted.
    @discardableResult
    func startOverKeepingDamagedFile() -> Bool { setDamagedFileAside(for: .startOver) }

    private func setDamagedFileAside(for attempt: SaveProblem.Attempt) -> Bool {
        do {
            _ = try store.setDamagedFileAside(today: today)
        } catch {
            saveProblem = SaveProblem(problem: error, attempt: attempt)
            return false
        }
        ownProblem = nil
        show(Ledger())
        return true
    }

    // MARK: Backup

    /// The person's own records as a file, never the sample. Nil when they couldn't be loaded.
    var backup: BackupDocument? { ownProblem == nil ? BackupDocument(data: Backup.write(own)) : nil }
    var backupFileName: String { Backup.fileName(today: today) }

    /// What opening this file would do. Nothing is written (FR-BAK-002).
    func restorePlan(from file: URL) throws(RestoreProblem) -> RestorePlan {
        // A file from the Files app is readable only between these two calls.
        let isScoped = file.startAccessingSecurityScopedResource()
        defer { if isScoped { file.stopAccessingSecurityScopedResource() } }
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch {
            throw .unreadable(error.localizedDescription)
        }
        return try restorePlan(from: data)
    }

    func restorePlan(from data: Data) throws(RestoreProblem) -> RestorePlan {
        do {
            return RestorePlan(try Backup.read(data, today: today), into: own)
        } catch {
            throw error == .unknownVersion ? .unknownVersion : .notABackup
        }
    }

    enum RestoreProblem: Error, Hashable {
        case notABackup, unknownVersion
        /// iOS couldn't open the file, for example because it isn't downloaded. With its own reason.
        case unreadable(String)
    }

    /// Restores with one write. A damaged ledger file is moved aside first.
    @discardableResult
    func restore(_ plan: RestorePlan) -> Bool {
        guard sample == nil else { return false }
        if ownProblem == .damaged, !setDamagedFileAside(for: .restore) { return false }
        return save({ $0 = plan.applied(to: $0) }, as: .restore)
    }

    // MARK: Widgets

    /// Only the person's own figures, and only when they were read.
    private func updateWidgets() {
        guard ownProblem == nil else { return }
        let snapshot = WidgetSnapshot(own, today: today, hidesAmounts: device.isLockOn)
        // When handing it over fails, the next refresh tries again.
        if snapshot != published, publish(snapshot) { published = snapshot }
    }

    static func publishToWidgets(_ snapshot: WidgetSnapshot) -> Bool {
        // Without the app group there are no widgets to tell.
        guard let folder = AppGroup.container else { return true }
        do {
            try snapshot.write(to: folder)
        } catch {
            return false
        }
        WidgetCenter.shared.reloadAllTimelines()
        return true
    }
}
