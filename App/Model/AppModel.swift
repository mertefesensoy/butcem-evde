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
    /// The first reading of the file hasn't ended: `ledger` is empty because nothing is known yet, and nothing
    /// can be changed. Always false in the sample (ADR-0018).
    var isLoading: Bool { sample == nil && isReading }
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
    /// What was deleted since the app opened, the last one at the end (FR-STO-004). They are put back in the
    /// opposite order, because each remembers its place among the records that were there then.
    private(set) var deletions: [Ledger.Deletion] = []
    /// What the undo bar offers to put back. Nil when its time is over; `undoDeletion()` still works then.
    var offeredDeletion: Ledger.Deletion? { offered > 0 ? deletions.last : nil }
    /// The money that was the last change, or nil: any other saved change forgets it (FR-GOL-005).
    private(set) var addition: Addition?
    /// What the undo bar offers to take back. Never together with a deletion.
    var offeredAddition: Addition? { offersAddition ? addition : nil }
    /// The new investment record whose money the bar says has left, until its time is over or something else changes.
    private(set) var offeredInvestment: Investment?
    /// Another number whenever there is something else to undo, and after an undo that couldn't be saved.
    private(set) var undoRound = 0
    /// The tab that a widget or a reminder asks for. `RootView` goes there and sets it back to nil. It waits here,
    /// because behind the lock there is no `RootView` yet.
    var askedTab: AppTab?
    /// Lock, sound and reminders. They belong to this phone and are in no backup.
    let device: DeviceSettings
    /// The language of the texts, for `NumberFormat`, months and durations.
    let language: Language

    /// Money that went into a goal.
    struct Addition: Identifiable {
        let id = UUID()
        let amount: Decimal
        /// All records as they were. Nothing else has changed since, or this would be gone.
        fileprivate let before: Ledger
    }

    /// Money that a new record of the kind "Yatırım" took out of money in hand.
    struct Investment: Identifiable, Equatable {
        let id = UUID()
        let amount: Decimal
        /// What was probably bought, for the form that the bar opens.
        let asset: AssetKind
    }

    /// Reads a widget's link. Any other link asks for nothing.
    func follow(_ link: URL) {
        if let asked = WidgetLink.tab(in: link).flatMap(AppTab.init(rawValue:)) { askedTab = asked }
    }

    struct SaveProblem: Identifiable, Hashable {
        let id = UUID()
        let problem: StorageProblem
        let attempt: Attempt
        /// It was a deletion: the record is still there.
        var wasDeletion: Bool { attempt == .deletion }

        /// What was being done. The words of the alert depend on it.
        enum Attempt: Hashable {
            case change, deletion, undo, restore
            /// "Boş başla", beside a damaged file.
            case startOver
        }
    }

    private var own = Ledger()
    /// From the start until the first reading has ended. Until then `own` says nothing about the person.
    private var isReading = true
    /// `refresh()` was called in that time, so it is called once more at the end.
    @ObservationIgnored private var missedRefresh = false
    @ObservationIgnored private var firstReading: Task<Void, Never>?
    private var sample: Ledger?
    private var ownProblem: StorageProblem?
    private var ownRepairs = 0
    /// How many of `deletions`, from the last one on, the bar still offers.
    private var offered = 0
    private var offersAddition = false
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
        let reader = store.reader, day = today
        firstReading = Task { [weak self] in
            // Detached, because the main actor has to draw meanwhile.
            let reading = await Task.detached(priority: .userInitiated) { reader.read(today: day) }.value
            self?.finishFirstReading(reading)
        }
        if showsSample { openSample() }
        device.lockChanged = { [weak self] in self?.updateWidgets() }
    }

    // MARK: Changing records

    /// Saves the ledger with this change, then shows it. Returns whether it was saved; if not, nothing has
    /// changed and `saveProblem` says why. While `isLoading` it does nothing and says nothing: no screen with
    /// records is there yet.
    @discardableResult
    func change(_ edit: (inout Ledger) -> Void) -> Bool {
        guard save(edit, as: .change) else { return false }
        stopOfferingUndo()
        // The main goal has one place: once a new one is there, the old one would overwrite it.
        let open = deletions.filter { !$0.isBack(in: ledger) }
        if open.count < deletions.count {
            deletions = open
            undoRound += 1
        }
        return true
    }

    /// Adds an amount to a goal and remembers the records as they were, so that it can be taken back.
    ///
    /// The bar doesn't offer that yet: this is saved while a sheet still covers the page. Call `offerAddition()`
    /// when the person sees the new level.
    @discardableResult
    func addMoney(_ amount: Decimal, to goal: Goal.ID) -> Bool {
        let before = ledger, day = today
        guard change({ $0.addToGoal(goal, amount: amount, today: day) }) else { return false }
        if ledger != before {
            addition = Addition(amount: amount, before: before)
            undoRound += 1
        }
        return true
    }

    /// The bar offers to take the money back from now on, for as long as it offers a deletion.
    func offerAddition() {
        guard addition != nil else { return }
        offersAddition = true
        undoRound += 1
    }

    /// Whether this investment record took its amount out of money in hand. Not when it is dated ahead and not while money
    /// in hand isn't counted.
    func leftMoneyInHand(_ record: LedgerTransaction) -> Bool {
        record.kind == .investment && record.day <= today && ledger.cashInHand(today: today) != nil
    }

    /// After a record has become an investment the bar says that its amount left money in hand, and offers to add the
    /// asset (FR-CSH-005).
    func offerAsset(for record: LedgerTransaction) {
        guard leftMoneyInHand(record) else { return }
        offeredInvestment = Investment(amount: record.amount, asset: record.category.builtIn?.boughtAsset ?? .stock)
        undoRound += 1
    }

    @discardableResult
    func deleteTransaction(_ id: String) -> Bool { delete { $0.deleteTransaction(id) } }
    @discardableResult
    func deleteAsset(_ id: String) -> Bool { delete { $0.deleteAsset(id) } }
    /// For goal money: it goes back to money in hand (FR-CSH-006).
    @discardableResult
    func deleteAssetReturningMoney(_ id: String) -> Bool { delete { $0.deleteAssetReturningMoney(id) } }
    @discardableResult
    func deleteDebt(_ id: String) -> Bool { delete { $0.deleteDebt(id) } }
    /// `Goal.mainID` empties the main goal; the assets in its account stay.
    @discardableResult
    func deleteGoal(_ id: String) -> Bool { delete { $0.deleteGoal(id) } }

    /// What "Geri al" and shaking the phone do: the last change that can be undone, first.
    @discardableResult
    func undoLast() -> Bool { addition == nil ? undoDeletion() : undoAddition() }

    private func undoAddition() -> Bool {
        guard let before = addition?.before else { return false }
        let isSaved = save({ $0 = before }, as: .undo)
        if !isSaved { offersAddition = true }
        undoRound += 1
        return isSaved
    }

    /// Puts the last deleted record back in its place (FR-STO-004). The bar then offers the one before, if its
    /// time isn't over: two wrong swipes take two taps.
    @discardableResult
    func undoDeletion() -> Bool {
        guard let deletion = deletions.last else { return false }
        let isSaved = save({ $0.undo(deletion) }, as: .undo)
        if isSaved {
            deletions.removeLast()
            offered = max(0, offered - 1)
        } else {
            // Shaking the phone used up what the undo manager knew, so there has to be a button to try again.
            offered = max(1, offered)
        }
        undoRound += 1
        return isSaved
    }
    /// The bar has been there long enough. Shaking the phone still undoes.
    func stopOfferingUndo() {
        offered = 0
        offersAddition = false
        offeredInvestment = nil
    }
    /// Other records are shown now. What was deleted or added has no place among them.
    private func forgetUndo() {
        deletions = []
        forgetAddition()
        offered = 0
        undoRound += 1
    }

    /// Deletes every record of the person. The only deletion without undo.
    @discardableResult
    func eraseEverything() -> Bool {
        guard sample == nil, !isLoading else { return false }
        do {
            try store.eraseEverything()
        } catch {
            saveProblem = SaveProblem(problem: error, attempt: .deletion)
            return false
        }
        show(Ledger())
        forgetUndo()
        return true
    }

    /// Something else has changed, or other records are shown.
    private func forgetAddition() {
        offeredInvestment = nil
        guard addition != nil else { return }
        addition = nil
        offersAddition = false
        undoRound += 1
    }

    private func delete(_ remove: (inout Ledger) -> Ledger.Deletion?) -> Bool {
        var removed: Ledger.Deletion?
        guard save({ removed = remove(&$0) }, as: .deletion), let deletion = removed else { return false }
        deletions.append(deletion)
        offered += 1
        undoRound += 1
        return true
    }

    private func save(_ edit: (inout Ledger) -> Void, as attempt: SaveProblem.Attempt) -> Bool {
        guard !isLoading else { return false }
        var changed = ledger
        edit(&changed)
        if changed == ledger { return true }
        if sample != nil {
            sample = changed
            forgetAddition()
            return true
        }
        do {
            try store.save(changed)
        } catch {
            saveProblem = SaveProblem(problem: error, attempt: attempt)
            return false
        }
        show(changed)
        forgetAddition()
        return true
    }

    private func show(_ saved: Ledger) {
        own = saved
        updateWidgets()
    }

    // MARK: Sample

    var isSample: Bool { sample != nil }

    /// Everything can be tried in it; nothing is written, neither to the file nor to the widgets.
    func openSample() {
        sample = Ledger.sample(today: today, language: language)
        forgetUndo()
    }
    func closeSample() {
        sample = nil
        forgetUndo()
    }

    // MARK: Loading and the clock

    /// Returns when the first reading has ended, whatever it found. For Siri, who may be the one that starts
    /// the app.
    func loaded() async { await firstReading?.value }

    private func finishFirstReading(_ reading: LedgerStore.Reading) {
        isReading = false
        take { () throws(StorageProblem) -> LedgerStore.Loaded in try store.load(reading) }
        if missedRefresh { refresh() }
    }

    /// Reads the file again, for "try again" and when the phone was unlocked. At once and not beside the screen:
    /// `loadProblem` stays until the result is known, so its page isn't taken away and brought back.
    func load() {
        guard !isReading else { return }
        take { () throws(StorageProblem) -> LedgerStore.Loaded in try store.load(today: today) }
    }

    private func take(_ load: () throws(StorageProblem) -> LedgerStore.Loaded) {
        do {
            let loaded = try load()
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
        guard !isReading else {
            missedRefresh = true
            return
        }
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
        forgetUndo()
        return true
    }

    // MARK: Backup

    /// The person's own records as a file, never the sample. Nil when they couldn't be loaded.
    var backup: BackupDocument? { ownProblem == nil && !isReading ? BackupDocument(data: Backup.write(own)) : nil }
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
        guard sample == nil, !isLoading else { return false }
        if ownProblem == .damaged, !setDamagedFileAside(for: .restore) { return false }
        guard save({ $0 = plan.applied(to: $0) }, as: .restore) else { return false }
        forgetUndo()
        return true
    }

    // MARK: Widgets

    /// Only the person's own figures, and only when they were read.
    private func updateWidgets() {
        guard ownProblem == nil, !isReading else { return }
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

private extension BuiltInCategory {
    /// What a record of this category bought. Nil when the category doesn't say it.
    var boughtAsset: AssetKind? {
        switch self {
        case .stockPurchase: .stock
        case .goldPurchase: .gold
        case .currencyPurchase: .currency
        case .otherInvestment: .other
        default: nil
        }
    }
}

private extension Ledger.Deletion {
    /// A record with its id is there, so putting this one back would overwrite it. The main goal is always there;
    /// for that one it means that it was set again.
    func isBack(in ledger: Ledger) -> Bool {
        switch self {
        case .transaction(let record, at: _): ledger.transactions.contains { $0.id == record.id }
        case .asset(let asset, at: _, returned: _): ledger.assets.contains { $0.id == asset.id }
        case .debt(let debt, at: _): ledger.debts.contains { $0.id == debt.id }
        case .goal(let goal, at: _) where goal.id == Goal.mainID: ledger.goal != Goal(id: Goal.mainID)
        case .goal(let goal, at: _): ledger.extraGoals.contains { $0.id == goal.id }
        }
    }
}
