import MoneyCore
import SwiftUI

/// What was tried when the file couldn't be written. Only somebody who typed something can keep what they typed.
enum SaveAttempt {
    /// A change to the records, or the deletion of some: the problem itself says which.
    case change
    case restore
    /// "Boş başla", beside a damaged file.
    case startOver
}

extension View {
    /// Says what wasn't done, why, and that nothing is lost (FR-STO-003).
    func saveProblemAlert(_ problem: Binding<AppModel.SaveProblem?>, after attempt: SaveAttempt = .change) -> some View {
        saveProblemAlert(attempt == .startOver ? "Yeni dosya açılamadı" : "Kaydedilmedi", problem, isDeletion: false, after: attempt)
            // Two alerts can't hang on one view, and one alert would change its title while it closes.
            .background { Color.clear.saveProblemAlert("Silinemedi", problem, isDeletion: true, after: attempt) }
    }

    private func saveProblemAlert(_ title: LocalizedStringKey, _ problem: Binding<AppModel.SaveProblem?>, isDeletion: Bool,
                                  after attempt: SaveAttempt) -> some View {
        alert(title, isPresented: Binding { problem.wrappedValue?.wasDeletion == isDeletion } set: { if !$0 { problem.wrappedValue = nil } },
              presenting: problem.wrappedValue) { _ in
            Button("Tamam", role: .cancel) {}
        } message: {
            Text($0.text(after: attempt))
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
    /// What is safe, and what to do.
    func text(after attempt: SaveAttempt) -> String {
        if wasDeletion {
            return String(localized: "Kayıtların olduğu gibi duruyor. Yeniden dene; olmazsa telefonunda biraz yer aç.")
        }
        switch attempt {
        case .restore:
            return String(localized: "Yedek yüklenemedi, kayıtların değişmedi. Telefonunda yer olduğundan emin olup yeniden dene.")
        case .startOver:
            return String(localized: "Okunamayan dosya olduğu gibi duruyor. Yeniden dene; olmazsa telefonunu yeniden başlat.")
        case .change:
            if problem == .full {
                return String(localized: "Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor.")
            }
            return String(localized: "Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene.")
        }
    }
}
