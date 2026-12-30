import SwiftUI

struct AnaEkran: View {
    @Environment(Depo.self) private var depo
    @Environment(\.scenePhase) private var evre
    @State private var gun = Gun.bugun()
    @State private var sekme = 0

    var body: some View {
        TabView(selection: $sekme) {
            OzetEkrani().tabItem { Label("Özet", systemImage: "house") }.tag(0)
            AylarEkrani().tabItem { Label("Aylar", systemImage: "calendar") }.tag(1)
            YatirimEkrani().tabItem { Label("Yatırım", systemImage: "chart.line.uptrend.xyaxis") }.tag(2)
            HedefEkrani().tabItem { Label("Hedef", systemImage: "flag") }.tag(3)
            BorcEkrani().tabItem { Label("Borç", systemImage: "creditcard") }.tag(4)
        }
        .environment(\.bugun, gun)
        // Uygulama gece açık kalırsa taksitler yeni güne göre yeniden hesaplanır.
        .onChange(of: evre) { gun = Gun.bugun() }
        #if DEBUG
        .onAppear {
            // Otomatik ekran görüntüleri: -ornek 1 -sekme 2
            let d = UserDefaults.standard
            if d.bool(forKey: "ornek") { depo.ornegiAc() }
            sekme = d.integer(forKey: "sekme")
        }
        #endif
        .alert("Bir sorun oluştu", isPresented: hataVar) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(depo.hata ?? "")
        }
    }

    private var hataVar: Binding<Bool> {
        Binding(get: { depo.hata != nil }, set: { if !$0 { depo.hata = nil } })
    }
}

private struct BugunAnahtari: EnvironmentKey { static let defaultValue = Gun.bugun() }
extension EnvironmentValues {
    var bugun: String {
        get { self[BugunAnahtari.self] }
        set { self[BugunAnahtari.self] = newValue }
    }
}
