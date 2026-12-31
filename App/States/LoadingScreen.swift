import SwiftUI

/// While the records are read for the first time : the launch screen's plain background, so that the short
/// moment it usually takes isn't seen, and Özet's skeleton once it takes long enough to notice. The card has no water
/// in it: its height would say an amount. It goes the moment the records are there.
struct LoadingScreen: View {
    /// Pictures show what comes after the wait.
    @State private var isLate = LaunchOptions.current.still

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            if isLate { page }
        }
        .task {
            // Cancelled when the records are there first.
            guard (try? await Task.sleep(for: Skeleton.delay)) != nil else { return }
            isLate = true
        }
    }

    private var page: some View {
        NavigationStack {
            List {
                Section { Rectangle().fill(Color(.systemFill)).frame(height: 220).listRowInsets(EdgeInsets()) }
                Section { SkeletonRows(count: 6) }
            }
            .listSectionSpacing(.compact)
            .skeleton("Kayıtların açılıyor")
            .navigationTitle("Özet")
        }
        .ready(.loading)
    }
}
