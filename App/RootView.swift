import MoneyCore
import SwiftUI

/// The five tabs, or the page that says why the records can't be shown, or nothing yet while they are read. Forms open here, over the tabs,
/// so that no screen has to know another one.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = LaunchOptions.current.startTab
    @State private var form: FormRoute?
    @State private var isWaterUnderBar = false

    var body: some View {
        #if DEBUG
        if LaunchOptions.current.sheet == .widgets { WidgetGallery() } else { app }
        #else
        app
        #endif
    }

    private var app: some View {
        Group { content }
            // Where a widget or a reminder leads. Out here, because it may be what starts the app: then the records
            // aren't there yet. `initial`, because the request can be older than this view.
            .onChange(of: model.askedTab, initial: true) {
                guard let asked = model.askedTab else { return }
                model.askedTab = nil
                tab = asked
            }
    }

    @ViewBuilder private var content: some View {
        if model.isLoading {
            LoadingScreen()
        } else if let problem = model.loadProblem {
            LoadProblemScreen(problem: problem)
        } else {
            tabs
                .showsUndoAndSaveProblems()
                .environment(\.openForm, OpenForm { form = $0 })
                .sheet(item: $form) { FormSheet(route: $0) }
                .task {
                    guard let sheet = LaunchOptions.current.sheet else { return }
                    // Only in the sample, which is never written.
                    if sheet.isEmptyTab, model.isSample { model.change { $0 = Ledger() } }
                    form = FormRoute(sheet, in: model.ledger)
                }
        }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            SummaryScreen().tabItem { Label("Özet", systemImage: "house") }.tag(AppTab.summary)
            MonthsScreen().tabItem { Label("Aylar", systemImage: "calendar") }.tag(AppTab.months)
            InvestingScreen().tabItem { Label("Yatırım", systemImage: "chart.pie") }.tag(AppTab.investing)
            // It shows the undo bar on its own pages, because the bar must not change the lake's height.
            GoalScreen(isWaterUnderBar: $isWaterUnderBar).tabItem { Label("Hedef", systemImage: "flag") }.tag(AppTab.goal)
            DebtsScreen().tabItem { Label("Borç", systemImage: "creditcard") }.tag(AppTab.debts)
        }
        .tint(tab.labelTint(onDarkGlass: isWaterUnderBar && AppTab.glassTurnsDark))
    }
}
