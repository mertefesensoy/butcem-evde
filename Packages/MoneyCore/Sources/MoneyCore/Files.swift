import Foundation

/// When iOS lets a file be read.
public enum FileProtection: Hashable, Sendable {
    /// Only while the phone is unlocked: the ledger.
    case complete
    /// From the first unlock after a restart: the widgets' snapshot, which is drawn on a locked phone too.
    case untilFirstUnlock
}

/// Reading and writing files, behind a protocol so that tests can make a disk full or a phone locked.
public protocol FileAccess: Sendable {
    func read(_ file: URL) throws -> Data
    /// Replaces the file completely or not at all. Creates the folder when it is missing.
    func write(_ data: Data, to file: URL, protection: FileProtection) throws
    /// Fails when there is already a file at `target`.
    func move(_ file: URL, to target: URL) throws
    func names(in folder: URL) throws -> [String]
    func remove(_ file: URL) throws
}

public struct DiskFiles: FileAccess {
    public init() {}

    public func read(_ file: URL) throws -> Data { try Data(contentsOf: file) }

    public func write(_ data: Data, to file: URL, protection: FileProtection) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file, options: DiskFiles.options(protection))
    }

    public func move(_ file: URL, to target: URL) throws { try FileManager.default.moveItem(at: file, to: target) }

    public func names(in folder: URL) throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: folder.path) }

    public func remove(_ file: URL) throws { try FileManager.default.removeItem(at: file) }

    static func options(_ protection: FileProtection) -> Data.WritingOptions {
        // Protection classes exist only on Apple's systems.
        #if canImport(Darwin)
        switch protection {
        case .complete: [.atomic, .completeFileProtection]
        case .untilFirstUnlock: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        }
        #else
        .atomic
        #endif
    }
}

/// Why the ledger can't be read or saved. Each has its own screen (FR-STO-003).
public enum StorageProblem: Error, Hashable, Sendable {
    /// The file is there but isn't a ledger. It is left as it is.
    case damaged
    /// The file was written by a later version of the app.
    case newerVersion
    /// The phone is locked. The file is fine; try again after unlocking.
    case locked
    /// There is no room left. The last saved version is intact.
    case full
    /// Anything else, with the system's own description for a report.
    case other(String)

    init(_ error: any Error) {
        self = switch FileFailure(error) {
        case .locked: .locked
        case .full: .full
        case .missing, .other: .other(String(describing: error))
        }
    }
}

/// What a system error means for us.
enum FileFailure {
    case missing, locked, full, other

    init(_ error: any Error) {
        self = .other
        let cocoa = error as? CocoaError
        // The reason underneath is more exact than the wrapper.
        if let posix = (cocoa?.userInfo[NSUnderlyingErrorKey] as? POSIXError) ?? (error as? POSIXError) {
            switch posix.code {
            case .ENOENT: self = .missing
            case .EPERM, .EACCES: self = .locked
            case .ENOSPC, .EDQUOT: self = .full
            default: break
            }
            if self != .other { return }
        }
        switch cocoa?.code {
        case .fileNoSuchFile, .fileReadNoSuchFile: self = .missing
        case .fileReadNoPermission, .fileWriteNoPermission: self = .locked
        case .fileWriteOutOfSpace: self = .full
        default: break
        }
    }
}
