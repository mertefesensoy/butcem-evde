import SwiftUI

/// A drawing of the shore, for a page that has nothing to show or can't show it. The names are the files in
/// Scenes.xcassets, drawn by scripts/art. It says nothing the words don't, so VoiceOver skips it.
struct SceneImage: View {
    enum Place: String, CaseIterable {
        case house = "ev"
        case washingLine = "aylar"
        case plant = "yatirim"
        case emptyJetty = "borc"
        case bowl = "hedef"
        case shutHouse = "kilitli"
        case brokenJetty = "bozuk-dosya"
        case bottle = "yeni-surum"
        case fullLake = "dolu-gol"
    }

    let place: Place
    /// The text is what matters: the larger it is, the less room the drawing takes.
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ place: Place) { self.place = place }

    var body: some View {
        Image("sahne-\(place.rawValue)")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: typeSize.isAccessibilitySize ? 150 : 240)
            .accessibilityHidden(true)
    }
}
