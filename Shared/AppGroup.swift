import Foundation
import MoneyCore

enum AppGroup {
    /// The folder the app and its widgets share, or nil when the build carries no entitlements.
    static var container: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: MoneyCore.appGroup)
    }
}
