import MoneyCore
import SwiftUI

/// Aylar: every month from the first record to this one, by year, newest first (docs/design/screens/aylar.md).
struct MonthsScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openForm) private var openForm
    /// The open month stays open while the app runs.
    @State private var path: [Month] = []
    @State private var typed = LaunchOptions.current.sheet == .search ? "market" : ""
    /// Nil while nothing is searched for: then the months are there.
    @State private var search: RecordSearch?

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if model.ledger.transactions.isEmpty {
                    EmptyPage("Henüz kayıt yok", scene: .washingLine,
                              text: "Bir gelir ya da gider yazınca ayların burada görünür.", button: "Kayıt ekle") {
                        openForm(.newRecord(.spending))
                    }
                    .ready(.emptyMonths)
                } else {
                    list.listSectionSpacing(.compact)
                        // Always in sight: a field that has to be pulled down isn't found.
                        .searchable(text: $typed, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("Kayıt ara"))
                }
            }
            .showsUndoBar()
            .navigationTitle("Aylar")
            .tabToolbar(add: "Kayıt ekle") { openForm(.newRecord(.spending)) }
            .navigationDestination(for: Month.self) { MonthScreen(month: $0) }
            .ready(.months)
        }
        .task(id: question) {
            let answer = await RecordSearch.answer(question, after: search, language: model.language)
            if Task.isCancelled { return }
            let isNew = answer?.words != search?.words
            search = answer
            // Once the typing has stopped: VoiceOver still reads the letters before that, and the next one cancels this.
            guard isNew, let answer, (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            AccessibilityNotification.Announcement(answer.spoken).post()
        }
        .task {
            if LaunchOptions.current.sheet == .month { path = [Month(model.today)] }
        }
    }

    private var question: RecordSearch.Question { .init(words: typed.withoutEdges, ledger: model.ledger) }

    @ViewBuilder private var list: some View {
        if let search, !question.words.isEmpty {
            List { FoundRecords(search: search) }.ready(.search)
        } else {
            months
        }
    }

    private var months: some View {
        let years = Dictionary(grouping: model.ledger.monthsToList(today: model.today), by: \.month.year)
            .sorted { $0.key > $1.key }
        return List {
            SampleNotice()
            ForEach(years, id: \.key) { year, months in
                Section {
                    ForEach(months.reversed()) { summary in
                        NavigationLink(value: summary.month) { MonthRow(summary: summary, language: model.language) }
                    }
                } header: {
                    Text(verbatim: String(year)).quiet()
                }
            }
        }
    }
}

private struct MonthRow: View {
    let summary: MonthSummary
    let language: Language
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let format = NumberFormat(language: language)
        let name = Text(verbatim: summary.month.nameWithoutYear(in: language))
        if summary.hasRecords {
            let income = format.lira(summary.income), spending = format.lira(summary.spending)
            AmountRow(name, format.signedLira(summary.left),
                      // At the largest sizes an amount can be wider than the line. Then "TL" may go to the next one.
                      note: typeSize.isAccessibilitySize ? Text("Gelir \(income), gider \(spending)") : Text("Gelir \(income.unbroken), gider \(spending.unbroken)"),
                      spokenNote: Text("Gelir \(income.spoken), gider \(spending.spoken)"),
                      tone: Palette.tone(summary.left))
        } else {
            AmountRow(name, "", note: Text("Kayıt yok"))
        }
    }
}
