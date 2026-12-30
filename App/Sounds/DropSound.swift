import AVFoundation

/// The drip that sounds when money lands in savings or a goal (FR-LAK-005).
///
/// It plays through an ambient audio session: the silent switch mutes it, and music from another app keeps
/// playing. It never fails out loud, because a missing sound must not get in the way of saving a record.
///
/// Only the signature moment plays it. Keep one for as long as the moment can happen:
/// `prepare()` before the drop starts to fall, `play()` when it lands.
@MainActor
final class DropSound {
    /// The setting, a Bool in `UserDefaults`. Never set means on, so give a toggle the same default:
    /// `@AppStorage(DropSound.settingKey) private var dropSound = true`.
    static let settingKey = "dropSound"

    private let defaults: UserDefaults
    /// Loaded the first time it is needed, and kept.
    private(set) var player: AVAudioPlayer?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var isOn: Bool {
        defaults.object(forKey: Self.settingKey) == nil || defaults.bool(forKey: Self.settingKey)
    }

    /// Loads the sound and wakes the audio hardware, so that `play()` is heard on time. Does nothing when the
    /// setting is off. The system lets go of the hardware after each play, so call it before every drop, and
    /// a moment before the drop starts to fall: waking the hardware can hold up the main thread.
    func prepare() {
        guard isOn else { return }
        load()
        player?.prepareToPlay()
    }

    /// Plays it from the start, also when the last one is still sounding. Does nothing when the setting is off.
    func play() {
        guard isOn else { return }
        load()
        player?.currentTime = 0
        player?.play()
    }

    /// Reads the file and chooses the audio session, once, without touching the hardware.
    func load() {
        guard player == nil else { return }
        guard let url = Bundle.main.url(forResource: "drip", withExtension: "wav") else {
            assertionFailure("drip.wav is not in the app")
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        player = try? AVAudioPlayer(contentsOf: url)
    }
}
