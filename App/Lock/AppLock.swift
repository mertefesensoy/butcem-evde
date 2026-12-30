import Observation

/// The rules of the lock and of the cover (FR-SEC-001, FR-SEC-002). It knows nothing of windows or of Face ID:
/// `LockGate` tells it what the scene does, and `ask` asks the person.
@MainActor @Observable
final class AppLock {
    enum Cover: Hashable {
        case none
        /// The app isn't in front: the app switcher must not show an amount.
        case plain
        /// Only the phone's owner can lift it.
        case locked
    }

    private(set) var isLocked: Bool
    /// The last question wasn't answered with a yes.
    private(set) var hasFailed = false
    /// False from a locked start until the first unlock. Until then the app's content isn't even built.
    private(set) var hasOpened: Bool

    /// True at first, so that a start without the lock shows no cover.
    private var isActive = true
    private var isAsking = false
    /// It asks once by itself: on opening, and after each return from the background.
    private var mayAsk: Bool
    @ObservationIgnored private let isOn: @MainActor () -> Bool
    @ObservationIgnored private let ask: @MainActor () async -> DeviceOwner.Answer

    /// - Parameters:
    ///   - isOn: the setting, read when the app goes to the background.
    ///   - ask: asks for the phone's owner.
    init(isOn: @escaping @MainActor () -> Bool, ask: @escaping @MainActor () async -> DeviceOwner.Answer) {
        self.isOn = isOn
        self.ask = ask
        let starts = isOn()
        isLocked = starts
        hasOpened = !starts
        mayAsk = starts
    }

    var cover: Cover { isLocked ? .locked : isActive ? .none : .plain }

    /// The scene is in front. Also after Control Centre and after the Face ID question itself.
    func becameActive() async {
        isActive = true
        if isLocked, mayAsk { await unlock() }
    }

    /// Something is in front of the app: the app switcher, Control Centre, a call, the Face ID question.
    func willResignActive() { isActive = false }

    func enteredBackground() {
        isActive = false
        guard isOn() else { return }
        isLocked = true
        hasFailed = false
        mayAsk = true
    }

    /// "Kilidi aç". While one question is open there is no second one.
    func unlock() async {
        guard isLocked, !isAsking else { return }
        isAsking = true
        // Said again if this question isn't answered with a yes either.
        hasFailed = false
        defer { isAsking = false }
        repeat {
            mayAsk = false
            switch await ask() {
            // Without a passcode the phone itself is open to anybody who holds it (ADR-0080).
            case .confirmed, .noPasscode:
                // The app went to the background while the question was open: that yes is for the time before.
                if mayAsk { break }
                isLocked = false
                hasFailed = false
                hasOpened = true
            case .refused:
                hasFailed = !mayAsk
            }
            // It came back meanwhile, when this question was still open and no new one could start.
        } while isLocked && mayAsk && isActive
    }
}
