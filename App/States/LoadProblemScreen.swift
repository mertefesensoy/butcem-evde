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
            ContentUnavailableView {
                Label { Text("Telefon kilitli") } icon: { SceneImage(.shutHouse) }
            } description: {
                Text("Kilidi açınca kayıtların görünür.").quiet()
            }
        case .damaged:
            ContentUnavailableView {
                Label { Text("Kayıtların okunamadı") } icon: { SceneImage(.brokenJetty) }
            } description: {
                Text("Dosya bozulmuş görünüyor. Olduğu gibi duruyor, üzerine bir şey yazılmadı.").quiet()
            } actions: {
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
            ContentUnavailableView {
                Label { Text("Uygulamayı güncelle") } icon: { SceneImage(.bottle) }
            } description: {
                Text("Kayıtların, uygulamanın daha yeni bir sürümüyle yazılmış. Olduğu gibi duruyorlar.").quiet()
            } actions: {
                tryAgain
                share
            }
        case .full, .other:
            ContentUnavailableView {
                Label { Text("Kayıtların şu anda açılamıyor") } icon: { SceneImage(.brokenJetty) }
            } description: {
                Text("Dosya olduğu gibi duruyor, üzerine bir şey yazılmadı. Yeniden dene; olmazsa telefonunu yeniden başlat.").quiet()
            } actions: {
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
