import MoneyCore
import SwiftUI

extension View {
    /// Says why a change wasn't saved, and that nothing is lost (FR-STO-003).
    func saveProblemAlert(_ problem: Binding<AppModel.SaveProblem?>) -> some View {
        alert("Kaydedilmedi", isPresented: Binding { problem.wrappedValue != nil } set: { if !$0 { problem.wrappedValue = nil } },
              presenting: problem.wrappedValue) { _ in
            Button("Tamam", role: .cancel) {}
        } message: {
            Text($0.text)
        }
    }
}

extension AppModel {
    /// The last problem, for a sheet that shows it itself: the alert over the tabs can't appear above a sheet.
    func takeSaveProblem() -> SaveProblem? {
        defer { saveProblem = nil }
        return saveProblem
    }
}

extension AppModel.SaveProblem {
    /// What happened, and that it is safe.
    var text: String {
        if wasDeletion { return String(localized: "Kayıt silinmedi, olduğu gibi duruyor.") }
        return switch problem {
        case .full: String(localized: "Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor.")
        case .damaged, .newerVersion, .locked, .other:
            String(localized: "Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene.")
        }
    }
}
