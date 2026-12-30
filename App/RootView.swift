import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            Text("Özet").tabItem { Label("Özet", systemImage: "house") }
            Text("Aylar").tabItem { Label("Aylar", systemImage: "calendar") }
            Text("Yatırım").tabItem { Label("Yatırım", systemImage: "chart.line.uptrend.xyaxis") }
            Text("Hedef").tabItem { Label("Hedef", systemImage: "flag") }
            Text("Borç").tabItem { Label("Borç", systemImage: "creditcard") }
        }
    }
}
