import MoneyCore
import SwiftUI

/// The five tabs, or the page that says why the records can't be shown. Forms open here, over the tabs,
/// so that no screen has to know another one.
struct RootView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = LaunchOptions.current.startTab
    @State private var form: FormRoute?

    var body: some View {
        #if DEBUG
        if LaunchOptions.current.sheet == .widgets { WidgetGallery() } else { app }
        #else
        app
        #endif
    }

    @ViewBuilder private var app: some View {
        if let problem = model.loadProblem {
            LoadProblemScreen(problem: problem)
        } else {
            tabs
                .showsUndoAndSaveProblems()
                .environment(\.openForm, OpenForm { form = $0 })
                .sheet(item: $form) { FormSheet(route: $0) }
                .onChange(of: model.askedTab, initial: true) { goToAskedTab() }
                .task {
                    if let sheet = LaunchOptions.current.sheet { form = FormRoute(sheet, in: model.ledger) }
                }
        }
    }

    /// Where a widget or a reminder leads.
    private func goToAskedTab() {
        guard let asked = model.askedTab else { return }
        model.askedTab = nil
        tab = asked
        // The tab would change behind the sheet, and nothing would seem to happen. What was typed stays.
        if !model.holdsTypedText { form = nil }
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            SummaryScreen().showsUndoBar().tabItem { Label("Özet", systemImage: "house") }.tag(AppTab.summary)
            MonthsScreen().showsUndoBar().tabItem { Label("Aylar", systemImage: "calendar") }.tag(AppTab.months)
            InvestingScreen().showsUndoBar().tabItem { Label("Yatırım", systemImage: "chart.pie") }.tag(AppTab.investing)
            GoalScreen().showsUndoBar().tabItem { Label("Hedef", systemImage: "flag") }.tag(AppTab.goal)
            DebtsScreen().showsUndoBar().tabItem { Label("Borç", systemImage: "creditcard") }.tag(AppTab.debts)
        }
        .tint(tab.labelTint)
    }
}
