import SwiftUI

/// Shows its content only while the app is unlocked, and covers it in the app switcher (FR-SEC-001, FR-SEC-002).
struct LockGate<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(AppModel.self) private var model

    var body: some View {
        #if DEBUG
        // States a picture can't reach by itself.
        switch LaunchOptions.current.sheet {
        case .lock: CoverPage(isLocked: true).ready(.lock)
        case .cover: CoverPage(isLocked: false).ready(.cover)
        case .damagedFile: LoadProblemScreen(problem: .damaged).ready(.damagedFile)
        case .lockedPhone: LoadProblemScreen(problem: .locked).ready(.lockedPhone)
        case .loading: LoadingScreen()
        default: gate
        }
        #else
        gate
        #endif
    }

    private var gate: some View { Gate(device: model.device, content: content) }
}

private struct Gate<Content: View>: View {
    let content: Content
    @State private var lock: AppLock
    @State private var window = CoverWindow()

    init(device: DeviceSettings, content: Content) {
        self.content = content
        _lock = State(initialValue: AppLock(isOn: { device.isLockOn }) {
            await DeviceOwner.confirm(String(localized: "Kayıtlarını göstermek için."))
        })
    }

    var body: some View {
        ZStack {
            if lock.hasOpened {
                content.accessibilityHidden(lock.cover != .none)
            } else {
                // The same page as in the window, for the moment before the scene is there.
                CoverPage(isLocked: true)
            }
        }
        // iOS posts these before it takes the app switcher's picture, and waits for what happens here.
        .onReceive(NotificationCenter.default.publisher(for: UIScene.willDeactivateNotification)) { note in
            lock.willResignActive()
            window.follow(lock, over: note.object as? UIWindowScene)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIScene.didEnterBackgroundNotification)) { note in
            lock.enteredBackground()
            window.follow(lock, over: note.object as? UIWindowScene)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIScene.didActivateNotification)) { note in
            activate(note.object as? UIWindowScene)
        }
        .onChange(of: lock.cover) { window.follow(lock, over: nil) }
        // The scene may have become active before this view listened.
        .task {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            if let scene = scenes.first(where: { $0.activationState == .foregroundActive }) { activate(scene) }
        }
    }

    private func activate(_ scene: UIWindowScene?) {
        window.follow(lock, over: scene)
        Task {
            await lock.becameActive()
            // Not left to `onChange` alone: a cover that stays would shut the person out.
            window.follow(lock, over: nil)
        }
    }
}

/// The cover's own window, above sheets and alerts. A view in the app's window would be under them.
@MainActor
private final class CoverWindow {
    private var window: UIWindow?
    private weak var scene: UIWindowScene?

    /// Shows, changes or removes the cover, without any animation.
    /// - Parameter scene: nil for the one that is known already.
    func follow(_ lock: AppLock, over scene: UIWindowScene?) {
        if let scene { self.scene = scene }
        guard lock.cover != .none else {
            window?.isHidden = true
            window = nil
            return
        }
        guard let scene = self.scene else { return }
        // Nobody types behind the lock, also not with a keyboard that is connected.
        if lock.isLocked { scene.windows.forEach { $0.endEditing(true) } }
        guard window == nil else { return }
        let cover = UIWindow(windowScene: scene)
        cover.windowLevel = .alert + 1
        cover.rootViewController = UIHostingController(rootView: LiveCover(lock: lock))
        cover.accessibilityViewIsModal = true
        cover.isHidden = false
        window = cover
    }
}

private struct LiveCover: View {
    let lock: AppLock

    var body: some View {
        CoverPage(isLocked: lock.isLocked, hasFailed: lock.hasFailed) {
            Task {
                let hadFailed = lock.hasFailed
                await lock.unlock()
                // The words were there already, so nothing changes on the page.
                if hadFailed, lock.hasFailed { sayItFailed() }
            }
        }
        .onChange(of: lock.hasFailed) { if lock.hasFailed { sayItFailed() } }
        .transaction { $0.animation = nil }
    }

    private func sayItFailed() { Announcement.first(String(localized: "Kilit açılmadı. Yeniden dene ya da telefonunun parolasını kullan.")) }
}

/// The house with its shutters closed over the wordmark, and "Kilidi aç" when the app is locked.
struct CoverPage: View {
    let isLocked: Bool
    var hasFailed = false
    var unlock: @MainActor () -> Void = {}
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            if isLocked, hasFailed, typeSize.isAccessibilitySize {
                // The sentence needs half the screen, so the picture makes room and the page can scroll.
                GeometryReader { screen in
                    ScrollView {
                        VStack(spacing: Space.large) {
                            sign(withHouse: false)
                            controls
                        }
                        .padding(Space.large)
                        .frame(maxWidth: .infinity, minHeight: screen.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            } else {
                sign(withHouse: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // Over the page, so that the word stays where it is when the button goes.
                    .overlay(alignment: .bottom) { if isLocked { controls.padding(Space.large) } }
            }
        }
    }

    private func sign(withHouse: Bool) -> some View {
        VStack(spacing: Space.large) {
            if withHouse { Image("sahne-kilitli").resizable().scaledToFit().frame(maxWidth: 240) }
            BrandWordmark()
                .fill(Palette.halka)
                .aspectRatio(Brand.wordmarkFrame.width / Brand.wordmarkFrame.height, contentMode: .fit)
                // It doesn't grow with the text: it is a sign, not something to read.
                .frame(maxWidth: 200)
        }
        .accessibilityElement(children: .ignore)
        // In the app switcher nothing is locked.
        .accessibilityLabel(isLocked ? Text("Bütçem Evde kilitli") : Text(verbatim: "Bütçem Evde"))
    }

    private var controls: some View {
        VStack(spacing: Space.medium) {
            if hasFailed {
                Text("Kilit açılmadı. Yeniden dene ya da telefonunun parolasını kullan.").quiet()
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FilledButton(Text("Kilidi aç"), action: unlock)
        }
    }
}
