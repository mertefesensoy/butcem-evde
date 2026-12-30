import Testing
@testable import Sip

/// Answers the lock's questions, and can do something while one is open.
@MainActor
private final class Owner {
    var isLockOn = true
    var answer = DeviceOwner.Answer.confirmed
    var questions = 0
    var whileAsked: @MainActor () async -> Void = {}

    func makeLock() -> AppLock {
        AppLock(isOn: { self.isLockOn }) {
            self.questions += 1
            let answer = self.answer
            await self.whileAsked()
            return answer
        }
    }
}

@MainActor
struct LockTests {
    private let owner = Owner()

    // covers: FR-SEC-001
    @Test func withoutTheLockTheAppIsOnlyCoveredWhileItIsNotInFront() async {
        owner.isLockOn = false
        let lock = owner.makeLock()
        #expect(lock.cover == .none && lock.hasOpened)
        lock.willResignActive()
        #expect(lock.cover == .plain)
        lock.enteredBackground()
        #expect(lock.cover == .plain)
        await lock.becameActive()
        #expect(lock.cover == .none && owner.questions == 0)
    }

    // covers: FR-SEC-002
    @Test func aLockedStartShowsNothingUntilTheOwnerIsThere() async {
        let lock = owner.makeLock()
        #expect(lock.cover == .locked && !lock.hasOpened)
        await lock.becameActive()
        #expect(lock.cover == .none && lock.hasOpened && owner.questions == 1)
    }

    // covers: FR-SEC-002
    @Test func aRefusalStaysLockedAndIsNotAskedAgainByItself() async {
        owner.answer = .refused
        let lock = owner.makeLock()
        await lock.becameActive()
        #expect(lock.cover == .locked && lock.hasFailed && !lock.hasOpened)
        // The question itself takes the app out of the front and back.
        lock.willResignActive()
        await lock.becameActive()
        #expect(owner.questions == 1)
        owner.answer = .confirmed
        await lock.unlock()
        #expect(lock.cover == .none && !lock.hasFailed && owner.questions == 2)
    }

    // covers: FR-SEC-002
    @Test func itLocksInTheBackgroundButNotBehindControlCentre() async {
        let lock = owner.makeLock()
        await lock.becameActive()
        lock.willResignActive()
        await lock.becameActive()
        #expect(lock.cover == .none && owner.questions == 1, "Control Centre doesn't lock")
        lock.willResignActive()
        lock.enteredBackground()
        #expect(lock.cover == .locked && lock.hasOpened, "what was open stays open behind the cover")
        await lock.becameActive()
        #expect(lock.cover == .none && owner.questions == 2)
    }

    /// The person confirmed, but the app had gone to the background in the meantime.
    // covers: FR-SEC-002
    @Test func anAnswerFromBeforeTheBackgroundOpensNothing() async {
        let lock = owner.makeLock()
        owner.whileAsked = { lock.enteredBackground() }
        await lock.becameActive()
        #expect(lock.cover == .locked && !lock.hasFailed)
        owner.whileAsked = {}
        await lock.becameActive()
        #expect(lock.cover == .none && owner.questions == 2)
    }

    /// The app came back while the old question was still open: a new one follows it.
    @Test func comingBackDuringAQuestionAsksOnceMore() async {
        let lock = owner.makeLock()
        owner.whileAsked = {
            self.owner.whileAsked = {}
            lock.enteredBackground()
            await lock.becameActive()
        }
        await lock.becameActive()
        #expect(lock.cover == .none && owner.questions == 2)
    }

    /// ADR-0080: nobody is shut out of their own records.
    // covers: FR-SEC-002
    @Test func aPhoneWithoutAPasscodeOpens() async {
        owner.answer = .noPasscode
        let lock = owner.makeLock()
        await lock.becameActive()
        #expect(lock.cover == .none && lock.hasOpened)
    }
}
