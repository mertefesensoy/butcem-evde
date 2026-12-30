import MoneyCore
import SwiftUI

extension View {
    /// Says what wasn't done, why, and that nothing is lost (FR-STO-003).
    func saveProblemAlert(_ problem: Binding<AppModel.SaveProblem?>) -> some View {
        // One alert for each title, because a single one would change its title while it closes. And each on a
        // view of its own, because two can't hang on one.
        saveProblemAlert("Kaydedilmedi", problem, after: [.change, .restore])
            .background { Color.clear.saveProblemAlert("Silinemedi", problem, after: [.deletion]) }
            .background { Color.clear.saveProblemAlert("Geri alınamadı", problem, after: [.undo]) }
            .background { Color.clear.saveProblemAlert("Yeni dosya açılamadı", problem, after: [.startOver]) }
    }

    private func saveProblemAlert(_ title: LocalizedStringKey, _ problem: Binding<AppModel.SaveProblem?>,
                                  after attempts: Set<AppModel.SaveProblem.Attempt>) -> some View {
        alert(title, isPresented: Binding { problem.wrappedValue.map { attempts.contains($0.attempt) } ?? false }
              set: { if !$0 { problem.wrappedValue = nil } }, presenting: problem.wrappedValue) { _ in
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
    /// What is safe, and what to do. Only somebody who typed something can keep what they typed.
    var text: String {
        switch attempt {
        case .deletion, .undo:
            String(localized: "Kayıtların olduğu gibi duruyor. Yeniden dene; olmazsa telefonunda biraz yer aç.")
        case .restore:
            String(localized: "Yedek yüklenemedi, kayıtların değişmedi. Telefonunda yer olduğundan emin olup yeniden dene.")
        case .startOver:
            String(localized: "Okunamayan dosya olduğu gibi duruyor. Yeniden dene; olmazsa telefonunu yeniden başlat.")
        case .change where problem == .full:
            String(localized: "Telefonunda yer kalmamış. Biraz yer açıp yeniden kaydet; yazdıkların burada duruyor.")
        case .change:
            String(localized: "Dosyaya yazılamadı. Yazdıkların burada duruyor; yeniden dene.")
        }
    }
}
