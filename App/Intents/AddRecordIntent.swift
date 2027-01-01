import AppIntents
import MoneyCore
import SwiftUI

/// Adds a record from Shortcuts or Siri without opening the app (FR-INT-001).
///
/// It goes through the app's own `AppModel` and never writes the file itself: with two writers, the open app
/// would save its older copy over the new record (ADR-0100). iOS asks to unlock the phone first, because the
/// ledger can't be read while it is locked.
struct AddRecordIntent: AppIntent {
    static let title: LocalizedStringResource = "Kayıt ekle"
    static let description = IntentDescription("Uygulamayı açmadan gelir, gider ya da yatırım ekler.")
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    @Parameter(title: "Tutar", requestValueDialog: "Kaç lira?")
    var amount: Double

    @Parameter(title: "Kategori", requestValueDialog: "Hangi kategori?")
    var category: CategoryEntity

    /// Siri never asks for it. With a fixed "Gider" here, "Maaş ekle" booked a salary as spending.
    @Parameter(title: "Tür", description: "Boş bırakırsan kategoriden anlaşılır.")
    var kind: RecordKind?

    @Dependency private var model: AppModel

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$amount) lira, \(\.$category) ekle") { \.$kind }
    }

    init() {}
    init(amount: Double, category: CategoryEntity, kind: RecordKind? = nil) {
        self.amount = amount
        self.category = category
        self.kind = kind
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let exact = Self.exact(amount) else {
            throw amount >= 1 ? $amount.needsValueError("Bu sayı çok büyük. Kaç lira?")
                : $amount.needsValueError("Tutar sıfırdan büyük olmalı. Kaç lira?")
        }
        await model.loaded()
        let record = try model.addRecord(exact, category: category, kind: kind?.stored)
        let written = NumberFormat(language: model.language).price(record.amount, in: .lira)
        // What the bar says in the app (FR-CSH-005).
        if model.leftMoneyInHand(record) {
            return .result(dialog: "\(record.kind.label): \(record.category.label), \(written) eklendi. Tutar eldeki parandan çıktı; aldığın varlığı uygulamada ekleyebilirsin.")
        }
        return .result(dialog: "\(record.kind.label): \(record.category.label), \(written) eklendi.")
    }

    /// What the person said, or nil when that can't be an amount. The shortest text of the number is what they
    /// said: 0.1 stays 0.1. From 10^16 on that text has an exponent, which no form accepts either.
    static func exact(_ amount: Double) -> Decimal? {
        guard case .success(let exact) = NumberInput(separator: ".").read(String(amount)), exact > 0 else { return nil }
        return exact
    }
}

extension AppModel {
    enum IntentProblem: Error, CustomLocalizedStringResourceConvertible {
        case cannotRead, cannotSave

        var localizedStringResource: LocalizedStringResource {
            switch self {
            case .cannotRead: "Kayıtların okunamadı. Uygulamayı aç."
            case .cannotSave: "Kaydedilemedi. Uygulamayı açıp oradan ekle."
            }
        }
    }

    /// Always into the person's own records: the sample is closed first. Without a kind, the category says it.
    func addRecord(_ amount: Decimal, category: CategoryEntity, kind said: TransactionKind? = nil) throws -> LedgerTransaction {
        refresh()
        if isSample { closeSample() }
        if isLoading || loadProblem != nil { throw IntentProblem.cannotRead }
        let kind = said ?? self.kind(of: TransactionCategory(stored: category.id))
        let record = LedgerTransaction(day: today, kind: kind, category: category.category(for: kind), amount: amount)
        guard change({ $0.put(record) }) else {
            saveProblem = nil // Said here, not in an alert the next time the app opens.
            throw IntentProblem.cannotSave
        }
        return record
    }

    /// The kind of a record when nobody says it. A built-in category belongs to exactly one kind, so a sale or a
    /// transfer stays out of the totals here too. For the person's own words it is the kind that most of their
    /// records with this category have, and spending for a new word.
    private func kind(of category: TransactionCategory) -> TransactionKind {
        if let builtIn = category.builtIn {
            return TransactionKind.allCases.first { $0.builtInCategories.contains(builtIn) } ?? .spending
        }
        let uses = Dictionary(grouping: ledger.transactions.filter { $0.category == category }, by: \.kind).mapValues(\.count)
        return TransactionKind.allCases.max { uses[$0, default: 0] < uses[$1, default: 0] } ?? .spending
    }
}

/// The kinds that count in a month. Sales, transfers and carry-overs are entered in the app.
enum RecordKind: String, AppEnum {
    case spending, income, investment

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tür"
    static let caseDisplayRepresentations: [RecordKind: DisplayRepresentation] = [
        .spending: "Gider", .income: "Gelir", .investment: "Yatırım",
    ]

    var stored: TransactionKind {
        switch self {
        case .spending: .spending
        case .income: .income
        case .investment: .investment
        }
    }
}

/// A category as Shortcuts shows it: a built-in one in the app's language, or the person's own words.
struct CategoryEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Kategori"
    static let defaultQuery = CategoryQuery()

    /// The stored word, which is the same in every language.
    let id: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: LocalizedStringResource(stringLiteral: TransactionCategory(stored: id).label)) }

    init(_ category: TransactionCategory) { id = category.stored }
    init(typed text: String) {
        // The label of a built-in category of any kind leads to that category.
        let kinds = TransactionKind.counted.map { TransactionCategory(typed: text, for: $0, label: \.label) }
        self.init(kinds.first { $0.builtIn != nil } ?? TransactionCategory(stored: text))
    }

    /// "Diğer" said for an income means "Diğer gelir".
    func category(for kind: TransactionKind) -> TransactionCategory {
        TransactionCategory(typed: TransactionCategory(stored: id).label, for: kind, label: \.label)
    }
}

struct CategoryQuery: EntityStringQuery {
    @Dependency private var model: AppModel

    func entities(for identifiers: [String]) async throws -> [CategoryEntity] {
        identifiers.map { CategoryEntity(TransactionCategory(stored: $0)) }
    }

    /// Any word is a category, as in the app's form.
    func entities(matching string: String) async throws -> [CategoryEntity] { [CategoryEntity(typed: string)] }

    @MainActor
    func suggestedEntities() async throws -> [CategoryEntity] {
        await model.loaded()
        return TransactionKind.counted.flatMap { model.ledger.suggestedCategories(for: $0) }.map(CategoryEntity.init)
    }
}

struct RecordShortcuts: AppShortcutsProvider {
    static let shortcutTileColor: ShortcutTileColor = .teal

    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddRecordIntent(), phrases: [
            "\(.applicationName) ile kayıt ekle",
            "\(.applicationName) ile \(\.$category) ekle",
        ], shortTitle: "Kayıt ekle", systemImageName: "plus")
    }
}

extension View {
    /// iOS learns the categories of "… ile Market ekle" only when the app says so: at launch, and when they change.
    func tellsSiriTheCategories(_ model: AppModel) -> some View { modifier(TellsSiriTheCategories(model: model)) }
}

private struct TellsSiriTheCategories: ViewModifier {
    let model: AppModel

    /// Nil until they are known.
    private var categories: [[TransactionCategory]]? {
        model.isLoading ? nil : TransactionKind.counted.map { model.ledger.suggestedCategories(for: $0) }
    }

    func body(content: Content) -> some View {
        content.task(id: categories) {
            if categories != nil { RecordShortcuts.updateAppShortcutParameters() }
        }
    }
}
