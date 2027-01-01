import Foundation
import MoneyCore

/// A place in a form that can be wrong, or that can take the keyboard.
enum FormField: Hashable {
    case amount, category, day, note
    case name, quantity, cost, price, dividends, rate
    case monthly, count, saved, target
    case priceOf(Asset.ID)
}

extension FormField {
    /// The field above or below this one. Nil at the ends, and when no field has the keyboard.
    static func neighbour(of field: FormField?, by step: Int, in fields: [FormField]) -> FormField? {
        guard let field, let place = fields.firstIndex(of: field), fields.indices.contains(place + step) else { return nil }
        return fields[place + step]
    }
}

/// The first thing in a form that keeps it from being saved.
struct FieldProblem: Error, Hashable {
    enum Reason: Hashable {
        case emptyName
        case number(NumberInput.Problem)
        case noCategory
        /// An instalment count that isn't a whole number from 1 to 600.
        case notACount
        /// More than a year ahead (FR-CAL-003).
        case tooFarAhead
    }

    let field: FormField
    let reason: Reason

    init(_ field: FormField, _ reason: Reason) {
        self.field = field
        self.reason = reason
    }
}

extension FieldProblem.Reason {
    func text(_ format: NumberFormat) -> String {
        switch self {
        case .emptyName: String(localized: "Bir ad yaz.")
        case .number(let problem): problem.text(format)
        case .noCategory: String(localized: "Bir kategori seç.")
        case .notACount: String(localized: "1 ile 600 arasında bir tam sayı yaz.")
        case .tooFarAhead: String(localized: "En fazla bir yıl sonrasını seçebilirsin.")
        }
    }
}

extension NumberInput.Problem {
    func text(_ format: NumberFormat) -> String {
        switch self {
        case .empty: String(localized: "Bir sayı yaz.")
        case .notANumber: String(localized: "Bu, sayı olarak okunamadı. Silip yeniden yaz, 12345 gibi.")
        case .ambiguous(let a, let b):
            String(localized: "İki türlü okunabiliyor: \(format.quantity(a)) ya da \(format.quantity(b)). Binleri ayırmadan yaz, 12345 gibi.")
        case .tooLarge: String(localized: "Daha küçük bir sayı yaz.")
        case .zero: String(localized: "Sıfırdan büyük bir sayı yaz.")
        }
    }
}

extension NumberInput {
    /// Reads what this phone's keypad types. The keypad follows the phone's region, not the app's language.
    static var keypad: NumberInput { NumberInput(locale: .current) }
}

extension NumberField {
    /// The number, which must be there and above zero.
    func needed(_ field: FormField) throws(FieldProblem) -> Decimal {
        do {
            return try required()
        } catch {
            throw FieldProblem(field, .number(error))
        }
    }

    /// The number, which must be typed. Zero is an answer too.
    func answered(_ field: FormField) throws(FieldProblem) -> Decimal {
        do {
            return isEmpty ? 0 : try value.get()
        } catch {
            throw FieldProblem(field, .number(error))
        }
    }

    /// The number, or zero when nothing was typed.
    func orZero(_ field: FormField) throws(FieldProblem) -> Decimal {
        do {
            return try optional()
        } catch {
            throw FieldProblem(field, .number(error))
        }
    }

    /// The number as far as it can be read while someone types. Nil when it is empty or can't be read.
    var readable: Decimal? { try? value.get() }
}

extension Day {
    /// This day, unless it lies after the latest one its record may get (FR-CAL-003). The calendar doesn't offer
    /// such a day, but the phone's clock can go back while the form is open.
    func notAfter(_ latest: Day) throws(FieldProblem) -> Day {
        if self > latest { throw FieldProblem(.day, .tooFarAhead) }
        return self
    }
}

extension String {
    /// Without the spaces around it.
    var withoutEdges: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A name, which must be there. The record's initialiser cuts it to the backup's limit.
    func needed(_ field: FormField) throws(FieldProblem) -> String {
        let name = withoutEdges
        if name.isEmpty { throw FieldProblem(field, .emptyName) }
        return name
    }
}

/// What stands under a number field (FR-NUM-003).
enum Reading: Hashable {
    case nothing
    /// The value with grouping and its unit, without the "=" before it.
    case understood(String)
    /// It can't be read yet. The person is still typing, so this isn't red.
    case unclear(String)
    /// "Kaydet" was refused because of this field.
    case wrong(String)

    init(_ number: NumberField, unit: Currency?, problem: FieldProblem.Reason?, format: NumberFormat) {
        if let problem {
            self = .wrong(problem.text(format))
            return
        }
        switch number.value {
        case .success(let value):
            self = .understood([format.quantity(value), unit?.rawValue].compactMap { $0 }.joined(separator: " "))
        case .failure(.empty): self = .nothing
        case .failure(let problem): self = .unclear(problem.text(format))
        }
    }
}
