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

/// A page with a drawing, one sentence that says what is the matter, one that says more, and what can be done.
///
/// Not iOS's `ContentUnavailableView`: that makes the drawing and the title one element, so the audit measured the
/// title's contrast in the drawing (run 52918650806), and it sizes the drawing like a symbol.
struct ScenePage<Actions: View>: View {
    private let title: LocalizedStringKey
    private let scene: SceneImage.Place
    private let text: LocalizedStringKey
    private let actions: Actions

    init(_ title: LocalizedStringKey, scene: SceneImage.Place, text: LocalizedStringKey, @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.scene = scene
        self.text = text
        self.actions = actions()
    }

    var body: some View {
        VStack(spacing: Space.standard) {
            SceneImage(scene)
            VStack(spacing: Space.small) {
                Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(text).quiet().font(.subheadline)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            actions
        }
        .frame(maxWidth: 420)
        .padding(.horizontal, Space.large)
    }
}

extension ScenePage where Actions == EmptyView {
    init(_ title: LocalizedStringKey, scene: SceneImage.Place, text: LocalizedStringKey) {
        self.init(title, scene: scene, text: text) { EmptyView() }
    }
}
