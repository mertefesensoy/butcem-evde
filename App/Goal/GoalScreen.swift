import MoneyCore
import SwiftUI

/// Hedef: how far am I, when will I get there, and let me put some in (docs/design/screens/hedef.md).
///
/// A full-screen lake while the goal has a price. Without one, the empty page, or the details list when
/// there is something in the goal account or a further goal.
struct GoalScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var player = DropPlayer()
    @State private var adding: Adding?
    @State private var showsDetails = false
    /// The page or sheet that the launch arguments ask for, once.
    @State private var opensWith = LaunchOptions.current.sheet

    /// The goal that "Para ekle" is open for.
    private struct Adding: Identifiable { let id: Goal.ID }

    private var progress: GoalProgress { model.ledger.goalProgress }

    var body: some View {
        NavigationStack {
            page
                .ready(.goal)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Ayarlar", systemImage: "gearshape") { openForm(.settings) }.tint(barTint)
                    }
                    if progress.isSet {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Ayrıntılar") {
                                player.finish()
                                showsDetails = true
                            }
                            .tint(barTint)
                        }
                    }
                }
                .navigationDestination(isPresented: $showsDetails) {
                    details
                        .navigationTitle("Ayrıntılar")
                        .navigationBarTitleDisplayMode(.inline)
                        .ready(.goalDetails)
                }
        }
        .sheet(item: $adding, onDismiss: letTheDropFall) { target in
            if let goal = goalProgress(target.id)?.goal {
                AddMoneySheet(goal: goal) { save($0, for: target.id) }.ready(.addMoney)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: player.landings)
        .onDisappear { player.settle() }
        .task {
            switch opensWith {
            case .goalDetails: showsDetails = true
            case .addMoney: adding = Adding(id: Goal.mainID)
            default: break
            }
            opensWith = nil
        }
    }

    private var barTint: Color { progress.isSet ? Palette.derin : Palette.gol }

    @ViewBuilder private var page: some View {
        if progress.isSet {
            lake
        } else if model.ledger.goalAccount.isEmpty, model.ledger.extraGoals.isEmpty {
            EmptyPage("Henüz hedef yok", systemImage: "flag",
                      text: "Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör.", button: "Hedef belirle") {
                openForm(.goal(id: Goal.mainID))
            }
            .navigationTitle("Hedef")
        } else {
            details.navigationTitle("Hedef")
        }
    }

    private var details: some View {
        GoalDetails(player: player) { adding = Adding(id: $0) }
    }

    // MARK: The lake

    private var lake: some View {
        let now = progress, old = player.old(for: now.id), start = player.start
        // Inside the bars, so the lake's lower edge, 0, is the tab bar's upper edge.
        return GeometryReader { space in
            ScrollViewReader { scroll in
                ScrollView {
                    TimelineView(.animation(paused: start == nil)) { clock in
                        let time = start.map { clock.date.timeIntervalSince($0) }
                        GoalLake(picture: frozen ?? GoalPicture(now: now, old: old, time: time, fades: reduceMotion),
                                 height: space.size.height) { adding = Adding(id: Goal.mainID) }
                    }
                    .background { surfaceMark }
                }
                .scrollBounceBehavior(.basedOnSize)
                .overlay {
                    if start != nil { SecondTap(player: player) }
                }
                // Large text makes the lake taller than the screen: bring the surface into view before the
                // sheet uncovers it.
                .onChange(of: old) {
                    if old != nil, start == nil {
                        scroll.scrollTo(Self.surface, anchor: UnitPoint(x: 0.5, y: 0.6))
                    }
                }
            }
        }
        .background {
            // Seen behind the bars, and when a long lake bounces.
            VStack(spacing: 0) {
                Palette.sig
                hasWater ? Palette.derin : Palette.sig
            }
            .ignoresSafeArea()
        }
        .navigationTitle(progress.goal.name.isEmpty ? String(localized: "Hedef") : progress.goal.name)
        .navigationBarTitleDisplayMode(.inline)
        // The scene is as bright in dark mode, so the bar and the status bar stay dark on light. iOS follows
        // the scheme only when the background is visible.
        .toolbarBackground(Palette.sig, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .modifier(OpaqueTabBar())
    }

    private static let surface = "surface"

    /// An invisible mark near the water's surface, to scroll to.
    private var surfaceMark: some View {
        GeometryReader { space in
            VStack(spacing: 0) {
                Color.clear.frame(height: max(0, (space.size.height - 1) * (1 - progress.level.fraction)))
                Color.clear.frame(height: 1).id(Self.surface)
            }
        }
        .accessibilityHidden(true)
    }

    /// The scene goes on under the tab bar in the colour of its lowest point.
    private var hasWater: Bool {
        let held = player.old(for: Goal.mainID)
        return (player.hasLanded ? progress : held ?? progress).level.fraction > 0
    }

    /// `-moment 380`: the scene as it is that long after the drop began to fall, for 50.000 lira, so that the
    /// water visibly rises. Nothing is saved.
    private var frozen: GoalPicture? {
        guard let milliseconds = LaunchOptions.current.moment else { return nil }
        var ledger = model.ledger
        ledger.addToGoal(amount: 50_000, today: model.today)
        return GoalPicture(now: ledger.goalProgress, old: progress, time: Double(milliseconds) / 1000, fades: reduceMotion)
    }

    // MARK: Adding money

    private func goalProgress(_ id: Goal.ID) -> GoalProgress? {
        id == Goal.mainID ? progress : model.ledger.extraGoalProgress.first { $0.id == id }
    }

    /// Saves first. The old level and numbers stay on screen until the drop lands.
    private func save(_ amount: Decimal, for id: Goal.ID) -> Bool {
        guard let before = goalProgress(id) else { return false }
        let today = model.today
        player.hold(before)
        let isSaved = model.change { $0.addToGoal(id, amount: amount, today: today) }
        if !isSaved { player.settle() }
        return isSaved
    }

    /// The sheet is gone.
    private func letTheDropFall() {
        guard let id = player.old?.id, let after = goalProgress(id) else { return }
        let format = NumberFormat(language: model.language)
        let news = String(localized: "\(format.progress(after.level)). Biriken \(format.lira(after.saved).spoken).")
        player.play(fading: reduceMotion) {
            var announcement = AttributedString(news)
            // VoiceOver is still reading what the closing sheet uncovered.
            announcement.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}

/// Before iOS 26 the tab bar is see-through over a scroll view that ends at its edge.
private struct OpaqueTabBar: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) { content } else { content.toolbarBackground(.visible, for: .tabBar) }
    }
}
