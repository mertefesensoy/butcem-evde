import MoneyCore
import SwiftUI

// One stand-in for each part that is still being built, so the app compiles and runs from the first day.
// Whoever builds the real one deletes its stand-in here, in the same commit. This is the one file that
// everybody may edit, and only to delete.

// MARK: Özet

struct SummaryScreen: View {
    var body: some View { NavigationStack { Text("Özet").ready(.summary) } }
}

// MARK: Aylar

struct MonthsScreen: View {
    var body: some View { NavigationStack { Text("Aylar").ready(.months) } }
}

// MARK: Yatırım

struct InvestingScreen: View {
    var body: some View { NavigationStack { Text("Yatırım").ready(.investing) } }
}

// MARK: Hedef

struct GoalScreen: View {
    var body: some View { NavigationStack { Text("Hedef").ready(.goal) } }
}

// MARK: Borç

struct DebtsScreen: View {
    var body: some View { NavigationStack { Text("Borç").ready(.debts) } }
}

// MARK: Forms

/// Draws the form for a route, inside a sheet.
struct FormSheet: View {
    let route: FormRoute
    var body: some View { Color.clear }
}

// MARK: States

/// Fills the window when the ledger can't be read: damaged, newer version, locked phone, other.
struct LoadProblemScreen: View {
    let problem: StorageProblem
    var body: some View { Color.clear }
}

extension View {
    /// The undo bar and the alert for a change that couldn't be saved, over the tabs.
    func showsUndoAndSaveProblems() -> some View { self }
}

// MARK: Lock

/// Shows its content only while the app is unlocked, and covers it in the app switcher.
struct LockGate<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View { content }
}
