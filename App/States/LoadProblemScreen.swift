import MoneyCore
import SwiftUI

/// Fills the window when the ledger can't be read: what happened, what is safe, and what to do.
struct LoadProblemScreen: View {
    let problem: StorageProblem
    @State private var isPicking = false
    @State private var asksToStartOver = false
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        // At the largest text the page is longer than the screen.
        GeometryReader { screen in
            ScrollView {
                page.frame(maxWidth: .infinity, minHeight: screen.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .restoresBackup(isPicking: $isPicking)
        .saveProblemAlert($model.saveProblem)
    }

    @ViewBuilder private var page: some View {
        switch problem {
        case .locked:
            // Without a button: it goes away by itself when iOS gives the file back.
            ScenePage("Telefon kilitli", scene: .shutHouse,
                      text: "Kilidi açınca kayıtların görünür.")
        case .damaged:
            ScenePage("Kayıtların okunamadı", scene: .brokenJetty,
                      text: "Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı.") {
                tryAgain
                Button { isPicking = true } label: { Text("Yedek yükle").isTallEnoughToTap() }
                share
                Button { asksToStartOver = true } label: { Text("Boş başla").isTallEnoughToTap() }
                    .confirmationDialog("Yeni bir dosyayla başlansın mı?", isPresented: $asksToStartOver, titleVisibility: .visible) {
                        Button("Boş başla") { model.startOverKeepingDamagedFile() }
                        Button("Vazgeç", role: .cancel) {}
                    } message: {
                        Text("Okunamayan dosya silinmez, telefonunda kalır.")
                    }
            }
        case .newerVersion:
            ScenePage("Uygulamayı güncelle", scene: .bottle,
                      text: "Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar.") {
                tryAgain
                share
            }
        case .full, .other:
            ScenePage("Kayıtların şu anda açılamıyor", scene: .brokenJetty,
                      text: "Dosya olduğu gibi duruyor, üzerine bir şey yazılmadı. Yeniden dene; olmazsa telefonunu yeniden başlat.") {
                tryAgain
                share
            }
        }
    }

    private var tryAgain: some View { FilledButton(Text("Yeniden dene")) { model.load() } }

    private var share: some View {
        ShareLink(item: model.file) { Text("Dosyayı paylaş").isTallEnoughToTap() }
    }
}
