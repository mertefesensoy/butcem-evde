import SwiftUI

/// The app's name standing on the lake, the picture in `brand/source/wordmark-lake.svg`.
///
/// It fills whatever space it gets: the word keeps its proportions in the middle, and the sky and the water
/// run on to the edges. For a cover or a first screen, not for a level: this water never moves.
struct BrandWordmarkInLake: View {
    var body: some View {
        ZStack {
            Brand.sig
            StillWater().fill(Brand.derin)
            WordPart(part: Brand.wordmarkAboveWater).fill(Brand.derin)
            WordPart(part: Brand.wordmarkSunkenDrop).fill(Brand.sig)
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "Bütçem Evde"))
        .accessibilityAddTraits(.isImage)
    }
}

private struct WordPart: Shape {
    let part: Path

    func path(in rect: CGRect) -> Path {
        part.applying(Brand.fit(Brand.wordmarkInLakeFrame, in: rect))
    }
}

private struct StillWater: Shape {
    func path(in rect: CGRect) -> Path {
        let surface = CGPoint(x: 0, y: Brand.wordmarkWaterline)
            .applying(Brand.fit(Brand.wordmarkInLakeFrame, in: rect)).y
        return Path(CGRect(x: rect.minX, y: surface, width: rect.width, height: rect.maxY - surface))
    }
}
