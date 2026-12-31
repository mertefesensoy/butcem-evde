import Foundation

/// The ledger's file. Only the app's process writes it.
///
/// Two promises (FR-STO-001): a change is on the disk before `save` returns, and a file that couldn't be
/// read is never overwritten. The second is why saving needs a successful `load` first: with a locked phone
/// or a damaged file the store refuses, however often it is asked.
public final class LedgerStore {
    public struct Loaded: Hashable, Sendable {
        public let ledger: Ledger
        /// There was no file yet.
        public let isNew: Bool
        /// Damaged fields that fell back to a safe value. The file as it was is kept before the next save.
        public let repairs: Int
    }

    fileprivate enum State: Sendable {
        case notLoaded
        /// No file was found. That is checked once more before the first one is written.
        case new
        /// `original` is the file as it was, when reading it needed repairs.
        case ready(original: Data?)
        case blocked(StorageProblem)
    }

    /// The ledger file, for sharing a damaged one.
    public let file: URL
    private let files: any FileAccess
    private var state = State.notLoaded

    public static let fileName = "ledger.json"
    private static let damagedName = "ledger-damaged", beforeRepairName = "ledger-before-repair"

    public init(folder: URL, files: any FileAccess = DiskFiles()) {
        file = folder.appendingPathComponent(LedgerStore.fileName, isDirectory: false)
        self.files = files
    }

    /// Application Support, which only this app can read and which is part of the phone's own backup.
    public static var defaultFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
    }

    /// Reads the ledger. May be called again, for example after the phone was unlocked.
    public func load(today: Day) throws(StorageProblem) -> Loaded { try load(reader.read(today: today)) }

    /// The same in two steps, so that the slow one can happen beside the screen. Until this second step the
    /// store hasn't loaded, and refuses to save (FR-STO-001).
    public func load(_ reading: Reading) throws(StorageProblem) -> Loaded {
        state = reading.state
        return try reading.result.get()
    }
    public var reader: Reader { Reader(file: file, files: files) }

    /// Reads the file without telling the store. It may be used on any thread.
    public struct Reader: Sendable {
        fileprivate let file: URL
        fileprivate let files: any FileAccess

        public func read(today: Day) -> Reading {
            let data: Data
            do {
                data = try files.read(file)
            } catch {
                if case .missing = FileFailure(error) {
                    return Reading(state: .new, result: .success(Loaded(ledger: Ledger(), isNew: true, repairs: 0)))
                }
                return Reading(StorageProblem(error))
            }
            do {
                let backup = try Backup.read(data, today: today, isLedgerFile: true)
                return Reading(state: .ready(original: backup.repairs > 0 ? data : nil),
                               result: .success(Loaded(ledger: backup.ledger, isNew: false, repairs: backup.repairs)))
            } catch {
                return Reading(error == .unknownVersion ? .newerVersion : .damaged)
            }
        }
    }

    /// What a reader found, for `load(_:)`.
    public struct Reading: Sendable {
        fileprivate let state: State
        fileprivate let result: Result<Loaded, StorageProblem>

        fileprivate init(state: State, result: Result<Loaded, StorageProblem>) {
            self.state = state
            self.result = result
        }
        fileprivate init(_ problem: StorageProblem) { self.init(state: .blocked(problem), result: .failure(problem)) }
    }

    /// Writes the ledger. When this throws, the last saved version is still there and the change must not
    /// be shown as done.
    public func save(_ ledger: Ledger) throws(StorageProblem) {
        switch state {
        case .notLoaded: throw .other("save before load")
        case .blocked(let problem): throw problem
        case .new: try checkStillMissing()
        case .ready(let original?): try keep(original)
        case .ready: break
        }
        do {
            try files.write(Backup.write(ledger), to: file, protection: .complete)
        } catch {
            throw StorageProblem(error)
        }
        state = .ready(original: nil)
    }

    /// Moves a damaged file aside, under a name with the date, and starts with an empty ledger. Only for a
    /// person who chose to; returns where the old file is. Does nothing but throw when the file isn't damaged.
    public func setDamagedFileAside(today: Day) throws(StorageProblem) -> URL {
        guard case .blocked(.damaged) = state else { throw .other("the file isn't damaged") }
        let target = try unusedFile("\(LedgerStore.damagedName)-\(today)") { target in try files.move(file, to: target) }
        state = .new
        return target
    }

    /// Deletes every record, and the copies this store made of damaged files. For a person who asked for
    /// it; there is no way back.
    public func eraseEverything() throws(StorageProblem) {
        switch state {
        case .notLoaded: throw .other("erase before load")
        case .blocked(let problem): throw problem
        case .new, .ready: break
        }
        // The copies go first. If one can't be deleted, the ledger is still what the screen shows.
        let folder = file.deletingLastPathComponent()
        do {
            for name in try files.names(in: folder)
            where name.hasPrefix(LedgerStore.damagedName) || name.hasPrefix(LedgerStore.beforeRepairName) {
                try files.remove(folder.appendingPathComponent(name, isDirectory: false))
            }
        } catch {
            // Without a folder there are no copies.
            if case .missing = FileFailure(error) {} else { throw StorageProblem(error) }
        }
        // Everything goes, so no copy of the original is made. If the file can't be written it is still there,
        // and the next save has to keep it.
        let before = state
        if case .ready = state { state = .ready(original: nil) }
        do {
            try save(Ledger())
        } catch {
            if case .ready = state { state = before }
            throw error
        }
    }

    // MARK: Guards

    private func block(_ problem: StorageProblem) -> StorageProblem {
        state = .blocked(problem)
        return problem
    }

    /// A file that appeared after `load` found none, or that can't be looked at now, isn't ours to replace.
    private func checkStillMissing() throws(StorageProblem) {
        do {
            _ = try files.read(file)
        } catch {
            if case .missing = FileFailure(error) { return }
            throw StorageProblem(error)
        }
        throw block(.other("a ledger file appeared after loading"))
    }

    /// Keeps the file as it was before repairs are written over it.
    private func keep(_ original: Data) throws(StorageProblem) {
        _ = try unusedFile(LedgerStore.beforeRepairName) { target in
            guard try isMissing(target) else { throw CocoaError(.fileWriteFileExists) }
            try files.write(original, to: target, protection: .complete)
        }
        state = .ready(original: nil)
    }

    private func isMissing(_ file: URL) throws -> Bool {
        do {
            _ = try files.read(file)
            return false
        } catch {
            if case .missing = FileFailure(error) { return true }
            throw error
        }
    }

    /// Tries `name.json`, `name-2.json` and so on until one isn't taken.
    private func unusedFile(_ name: String, _ use: (URL) throws -> Void) throws(StorageProblem) -> URL {
        var number = 1
        while true {
            let target = file.deletingLastPathComponent()
                .appendingPathComponent(number == 1 ? "\(name).json" : "\(name)-\(number).json", isDirectory: false)
            do {
                try use(target)
                return target
            } catch let error as CocoaError where error.code == .fileWriteFileExists && number < 1000 {
                number += 1
            } catch {
                throw StorageProblem(error)
            }
        }
    }
}
