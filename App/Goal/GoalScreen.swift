import MoneyCore
import SwiftUI

/// Hedef: how far am I, when will I get there, and let me put some in (docs/design/screens/hedef.md).
///
/// A full-screen lake while the goal has a price. Without one, the empty page, or the details list when
/// there is something in the goal account or a further goal.
struct GoalScreen: View {
    /// Whether the tab bar stands over the lake's water and nothing else, for the colour of its label.
    @Binding var isWaterUnderBar: Bool
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var player = DropPlayer()
    @State private var adding: Adding?
    /// What lies over the page. A list and not a Boolean: when a Boolean pushed the page during the start, SwiftUI
    /// sometimes laid it out again and again, for up to a minute on a simulator
    /// (docs/implementations/2026-12-31-ayrintilar-opens-slowly.md).
    @State private var path: [Pushed] = []
    /// The page or sheet that the launch arguments ask for, once.
    @State private var opensWith = LaunchOptions.current.sheet
    @State private var stopsAt = LaunchOptions.current.moment

    /// The goal that "Para ekle" is open for.
    private struct Adding: Identifiable { let id: Goal.ID }

    private enum Pushed { case details }

    /// In large text the lake is higher than the screen and scrolls.
    @State private var lakeFits = false

    private var progress: GoalProgress { model.ledger.goalProgress }

    var body: some View {
        NavigationStack(path: $path) {
            page
                .ready(.goal)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            player.finishAtOnce()
                            openForm(.settings)
                        } label: {
                            Label("Ayarlar", systemImage: "gearshape").foregroundStyle(barTint)
                        }
                        .modifier(LakeBarButton(isOverLake: progress.isSet))
                    }
                    if progress.isSet {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button {
                                player.finishAtOnce()
                                path = [.details]
                            } label: {
                                Text("Ayrıntılar").foregroundStyle(barTint)
                            }
                            .modifier(LakeBarButton(isOverLake: true))
                        }
                    }
                }
                .navigationDestination(for: Pushed.self) { _ in
                    details
                        .navigationTitle("Ayrıntılar")
                        .navigationBarTitleDisplayMode(.inline)
                        .ready(.goalDetails)
                }
        }
        .sheet(item: $adding, onDismiss: letTheDropFall) { target in
            if let goal = goalProgress(target.id)?.goal {
                AddMoneySheet(goal: goal) { save($0, for: target.id) }
                    .ready(.addMoney)
                    .onAppear { player.getReady() }
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: player.landings)
        // Another tab, another app, or back to the lake while a drop falls in a bowl: nobody sees it land, so it
        // makes no sound (ADR-0021).
        .onDisappear { player.settle() }
        .onChange(of: phase) { before, _ in
            if before == .active { player.settle() }
        }
        .onChange(of: path) {
            if path.isEmpty { player.settle() }
        }
        .onAppear(perform: stopTheMoment)
        .task {
            switch opensWith {
            case .goalDetails: path = [.details]
            case .addMoney: askAmount(for: Goal.mainID)
            default: break
            }
            opensWith = nil
        }
        .onChange(of: progress.isSet && hasWater && lakeFits && path.isEmpty, initial: true) { isWaterUnderBar = $1 }
        // The tab view's tint is only for the tab's label: `AppTab.labelTint`.
        .tint(Palette.gol)
    }

    private var barTint: Color { progress.isSet ? Palette.derin : Palette.gol }

    @ViewBuilder private var page: some View {
        if progress.isSet {
            lake
        } else if model.ledger.goalAccount.isEmpty, model.ledger.extraGoals.isEmpty {
            EmptyPage("Henüz hedef yok", scene: .bowl,
                      text: "Fiyatını yaz; ne kadarının tamam olduğunu ve ne kadar süreceğini gör.", button: "Hedef belirle") {
                openForm(.goal(id: Goal.mainID))
            }
            .showsUndoBar()
            .ready(.emptyGoal)
            .navigationTitle("Hedef")
        } else {
            details.navigationTitle("Hedef")
        }
    }

    private var details: some View {
        GoalDetails(player: player, addMoney: askAmount).showsUndoBar()
    }

    // MARK: The lake

    private var lake: some View {
        let now = progress, old = player.old(for: now.id), isMoving = player.isMoving(for: now.id)
        // Inside the bars, so the lake's lower edge, 0, is the tab bar's upper edge.
        return GeometryReader { space in
            ScrollViewReader { scroll in
                ScrollView {
                    TimelineView(.animation(paused: !isMoving)) { clock in
                        GoalLake(picture: GoalPicture(now: now, old: old, time: player.time(at: clock.date), fades: reduceMotion),
                                 height: space.size.height) { askAmount(for: now.id) }
                    }
                    .background { surfaceMark }
                    .onGeometryChange(for: Bool.self) { [height = space.size.height] in $0.size.height <= height + 1 } action: { lakeFits = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .tapFinishes(player)
                // Large text makes the lake taller than the screen: bring the surface into view before the
                // sheet uncovers it.
                .onChange(of: old) {
                    if old != nil, !isMoving {
                        scroll.scrollTo(Self.surface, anchor: UnitPoint(x: 0.5, y: 0.6))
                    }
                }
                // Here and not around the stack: the lake's height is its scale, so it is measured without the bar,
                // and an inset around a NavigationStack doesn't reach the scroll views in it, so that the bar would
                // cover "Para ekle" with no way to scroll clear of it.
                .showsUndoBar()
            }
        }
        // Nor may the keypad of "Para ekle" change the height.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .background {
            // Seen behind the bars, and when a long lake bounces.
            VStack(spacing: 0) {
                Palette.sig
                hasWater ? Palette.enDip : Palette.sig
            }
            // The first money: the strip under the tab bar turns to water while the lake rises, not in one frame.
            .animation(.easeOut(duration: 0.25), value: hasWater)
            .ignoresSafeArea()
        }
        .navigationTitle(progress.goal.name.isEmpty ? String(localized: "Hedef") : progress.goal.name)
        .navigationBarTitleDisplayMode(.inline)
        // The scene is as bright in dark mode, so the bar and the status bar stay dark on light. iOS follows
        // the scheme only when the background is visible.
        .toolbarBackground(Palette.sig, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .modifier(LakeTabBar(isWaterUnderBar: isWaterUnderBar))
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

    // MARK: Adding money

    private func goalProgress(_ id: Goal.ID) -> GoalProgress? {
        id == Goal.mainID ? progress : model.ledger.extraGoalProgress.first { $0.id == id }
    }

    /// VoiceOver can get here while a drop still falls; that one lands before the sheet covers it.
    private func askAmount(for id: Goal.ID) {
        player.finishAtOnce()
        adding = Adding(id: id)
    }

    /// Saves first. The old level and numbers stay on screen until the drop lands.
    private func save(_ amount: Decimal, for id: Goal.ID) -> Bool {
        guard let before = goalProgress(id) else { return false }
        player.hold(before)
        let isSaved = model.addMoney(amount, to: id)
        if !isSaved { player.settle() }
        return isSaved
    }

    /// The sheet is gone.
    private func letTheDropFall() {
        guard let id = player.old?.id, let after = goalProgress(id) else { return }
        let format = NumberFormat(language: model.language)
        let news = String(localized: "\(format.progress(after.level)). Biriken \(format.lira(after.saved).spoken). Geri alabilirsin.")
        player.play(fading: reduceMotion) {
            model.offerAddition()
            var announcement = AttributedString(news)
            // VoiceOver is still reading what the closing sheet uncovered.
            announcement.accessibilitySpeechAnnouncementPriority = .high
            AccessibilityNotification.Announcement(announcement).post()
        }
    }

    // MARK: Pictures and tests

    /// `-moment 380`: the moment stands still that long after the drop began to fall, until a tap finishes it;
    /// with `-sheet ayrintilar` it is the first further goal's. A twentieth of the price goes in, so that the
    /// water visibly rises. `-filled 95` first fills the goal so far that it ends at 95%. Only in the sample,
    /// where nothing is written.
    private func stopTheMoment() {
        #if DEBUG
        guard let milliseconds = stopsAt, model.isSample,
              let goal = opensWith == .goalDetails ? model.ledger.extraGoalProgress.first : progress else { return }
        stopsAt = nil
        let step = goal.goal.price / 20, today = model.today
        let missing = goal.goal.price * Decimal(UserDefaults.standard.integer(forKey: "filled")) / 100 - step - goal.saved
        if missing > 0 { model.change { $0.addToGoal(goal.id, amount: missing, today: today) } }
        if save(step, for: goal.id) { player.stand(at: Double(milliseconds) / 1000) }
        #endif
    }
}

extension AppTab {
    /// The tint of the selected tab, for the `TabView`. iOS 26 draws the label on glass, and over the lake's water
    /// that glass is dark: `gol` was 4.29:1 there, and 3.82:1 with a text behind it. In the neighbours' colour the
    /// label can be read, and the pill still says which tab it is. Özet has a lake too, which slides under the bar.
    ///
    /// Black isn't the neighbours' colour everywhere: when Hedef opens with water under the whole bar, iOS 26 turns the
    /// glass dark and the neighbours white, in light mode too. Black was 2.58:1 there and white is 7.12:1. Where a lake
    /// scrolls under the bar the glass stays light: there black has 5.9:1 on Hedef and 6.9:1 on Özet, and white would
    /// have 3 (pictures of run 52962035795).
    func labelTint(onDarkGlass: Bool) -> Color {
        switch self {
        case .goal: onDarkGlass ? .white : .primary
        case .summary: .primary
        case .months, .investing, .debts: Palette.gol
        }
    }

    /// iOS 27's glass stays light over the water, and white would have 3.96:1 on it.
    static var glassTurnsDark: Bool {
        if #available(iOS 27, *) { return false }
        if #available(iOS 26, *) { return true }
        return false
    }
}

/// White like "Para ekle". iOS 26's own glass took the lake's colour: bright turquoise, and in dark mode a grey that
/// differed from the page by 1.2 to 1 (pictures of run 52946926683). iOS still draws the button: on iOS 27 it is
/// white, on iOS 26 the glass still gives the white a touch of the lake (pictures of run 52962035795).
private struct LakeBarButton: ViewModifier {
    let isOverLake: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *), isOverLake { content.buttonStyle(.borderedProminent).tint(Color.white) } else { content }
    }
}

/// Before iOS 26 the tab bar is see-through over a scroll view that ends at its edge.
///
/// iOS 26 chooses light or dark glass by what lies behind it, and over the water it once kept the light one, where the
/// white name of `AppTab.labelTint` had 1.8:1 (run 53178186625). So the app asks for the dark one. iOS follows a scheme
/// only on a visible background; this one has the colour that lies there anyway. Values and no `if`, which would build
/// the lake anew.
private struct LakeTabBar: ViewModifier {
    let isWaterUnderBar: Bool

    func body(content: Content) -> some View {
        if #available(iOS 27, *) {
            content
        } else if #available(iOS 26, *) {
            content
                .toolbarBackground(isWaterUnderBar ? AnyShapeStyle(Palette.enDip) : AnyShapeStyle(.clear), for: .tabBar)
                .toolbarBackground(isWaterUnderBar ? .visible : .automatic, for: .tabBar)
                .toolbarColorScheme(isWaterUnderBar ? .dark : nil, for: .tabBar)
        } else {
            content.toolbarBackground(.visible, for: .tabBar)
        }
    }
}
