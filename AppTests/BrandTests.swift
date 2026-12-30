import AVFoundation
import Foundation
import MoneyCore
import SwiftUI
import Testing
@testable import Sip

@MainActor
struct BrandTests {
    private let square = CGRect(x: 0, y: 0, width: 100, height: 100)

    // MARK: The bowl

    // covers: FR-LAK-003
    @Test(arguments: [0, 0.5, 1])
    func theWatersHeightIsAShareOfTheInside(level: Double) {
        let inside = BowlWater.inside(of: square)
        #expect(inside == CGRect(x: 10, y: 10, width: 80, height: 80))
        #expect(Double(BowlWater.height(at: level, in: square) / inside.height) == level)
    }

    // covers: FR-LAK-003
    @Test(arguments: [0.02, 0.25, 0.439, 0.5, 0.75, 0.98])
    func theWaterIsDrawnUpToThatHeight(level: Double) {
        let water = BowlWater(level: level).path(in: square)
        let surface = 90 - 80 * level
        #expect(abs(water.boundingRect.minY - surface) < 0.01)
        #expect(water.contains(CGPoint(x: 50, y: surface + 0.1)))
        #expect(!water.contains(CGPoint(x: 50, y: surface - 0.1)))
    }

    // covers: FR-LAK-003
    @Test func anEmptyBowlHasNoWaterAndAFullOneNoGap() {
        #expect(BowlWater(level: 0).path(in: square).isEmpty)
        let full = BowlWater(level: 1).path(in: square).boundingRect
        #expect(full.contains(BowlWater.inside(of: square)))
        // The water stays under the ring, whose outer edge is the bowl's own.
        #expect(square.insetBy(dx: 5, dy: 5).contains(full))
    }

    // covers: FR-LAK-003
    @Test func aLevelOutsideTheRangeIsClamped() {
        #expect(Bowl(level: -0.2).level == 0)
        #expect(Bowl(level: 1.4).level == 1)
        #expect(Bowl(level: .infinity).level == 1)
        #expect(Bowl(level: .nan).level == 0)
        // A spring may overshoot while it is drawn.
        #expect(BowlWater(level: 1.05).path(in: square) == BowlWater(level: 1).path(in: square))
        #expect(BowlWater(level: -0.05).path(in: square).isEmpty)
    }

    // covers: FR-NUM-005, FR-LAK-003
    @Test func theSpokenPercentageIsTheWrittenOne() {
        #expect(Bowl.percentage(0.4392, language: .turkish) == "%43,9")
        #expect(Bowl.percentage(0.99999, language: .turkish) == "%99,9")
        #expect(Bowl.percentage(1, language: .turkish) == "%100,0")
    }

    // MARK: The mark and the wordmark

    // covers: NFR-BRD-001
    @Test func theMarkHasTheKitsMeasures() {
        let mark = BrandMark().path(in: CGRect(origin: .zero, size: Brand.markFrame.size))
        let box = mark.boundingRect
        #expect(abs(box.minX - 4) < 0.01 && abs(box.maxX - 96) < 0.01)
        #expect(abs(box.minY - 14.4) < 0.01 && abs(box.maxY - 74) < 0.01)
        #expect(mark.contains(CGPoint(x: 50, y: 23)), "the bead")
        #expect(!mark.contains(CGPoint(x: 50, y: 35)), "the bead never touches the column")
        #expect(mark.contains(CGPoint(x: 50, y: 40)), "the column")
    }

    // covers: NFR-BRD-001
    @Test func theNamesThreeDropsAreRoundAndAlike() {
        let word = BrandWordmark().path(in: Brand.wordmarkFrame)
        for middle in [CGPoint(x: 74, y: -62.9), CGPoint(x: 95, y: -62.9), CGPoint(x: 177.2, y: 15)] {
            #expect(word.contains(middle))
            // Round, with a radius of 6.6: every way out crosses the edge between 6.3 and 6.9.
            for step in 0..<8 {
                let way = CGFloat(step) * .pi / 4
                let near = CGPoint(x: middle.x + 6.3 * cos(way), y: middle.y + 6.3 * sin(way))
                let far = CGPoint(x: middle.x + 6.9 * cos(way), y: middle.y + 6.9 * sin(way))
                #expect(word.contains(near) && !word.contains(far))
            }
        }
        #expect(!word.contains(CGPoint(x: 29.6, y: -24.5)), "the b's inside is open")
        #expect(word.contains(CGPoint(x: 12, y: -30)), "its stem isn't")
        // On the lake the ç's drop lies deeper, under the water.
        #expect(Brand.wordmarkSunkenDrop.boundingRect.minY > Brand.wordmarkWaterline)
        #expect(!Brand.wordmarkAboveWater.contains(CGPoint(x: 177.2, y: 15)))
    }

    // covers: NFR-BRD-001
    @Test func thePartsOfTheDropStartFromNothing() {
        #expect(Brand.ripples(spread: 0, at: .zero, unit: 1).isEmpty)
        #expect(Brand.column(height: 0, at: .zero, unit: 1).boundingRect.height < 0.01)
        let column = Brand.column(at: .zero, unit: 1).boundingRect
        #expect(abs(column.minY + Brand.columnRise) < 0.01)
    }

    // covers: NFR-BRD-001
    @Test func theAppCarriesItsIcon() {
        let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]
        let primary = icons?["CFBundlePrimaryIcon"] as? [String: Any]
        #expect(primary?["CFBundleIconName"] as? String == "AppIcon")
    }

    /// Keeps a picture of the drawings with the results, for a person to look at.
    @Test func aPictureOfTheDrawings() throws {
        for scheme in [ColorScheme.light, .dark] {
            // On a busy machine the drawing sometimes isn't ready in time and iOS writes no PNG (run 52702595350:
            // "image provider timed out"). Drawn again, it is; a drawing that never comes still fails.
            var drawn: Data?
            for _ in 1...3 where drawn == nil {
                let renderer = ImageRenderer(content: BrandSheet().environment(\.colorScheme, scheme))
                renderer.scale = 3
                drawn = renderer.uiImage?.pngData()
            }
            let picture = try #require(drawn)
            Attachment.record(picture, named: "brand-\(scheme == .dark ? "dark" : "light").png")
        }
    }

    // MARK: The drip

    // covers: FR-LAK-005
    @Test func theDripIsOnUntilItIsTurnedOff() throws {
        let name = "BrandTests.drip"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.removePersistentDomain(forName: name)
        let drip = DropSound(defaults: defaults)
        #expect(drip.isOn)
        defaults.set(false, forKey: DropSound.settingKey)
        #expect(!drip.isOn)
        drip.prepare()
        drip.play()
        #expect(drip.player == nil, "a sound that is off never touches the audio session")
        defaults.set(true, forKey: DropSound.settingKey)
        #expect(drip.isOn)
    }

    // covers: FR-LAK-005
    @Test func theDripIsShortAndObeysTheSilentSwitch() throws {
        let drip = DropSound()
        drip.load()
        let player = try #require(drip.player, "the app has no drip.wav it can play")
        #expect(player.duration > 0.1 && player.duration < 0.2)
        #expect(AVAudioSession.sharedInstance().category == .ambient)
    }
}

/// Every drawing at a few sizes.
private struct BrandSheet: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ForEach([0, 0.02, 0.439, 0.75, 0.98, 1], id: \.self) { Bowl(level: $0).frame(width: 44) }
            }
            HStack(spacing: 12) {
                Bowl(level: 0.439).frame(width: 160)
                Bowl(level: 0.439, oneColour: true).frame(width: 44)
                Bowl(level: 0.439).frame(width: 20)
            }
            HStack(spacing: 12) {
                BrandMark().fill(colorScheme == .dark ? Brand.suDark : Brand.derin)
                    .aspectRatio(Brand.markFrame.size, contentMode: .fit)
                BrandWordmark().fill(colorScheme == .dark ? Brand.suDark : Brand.derin)
                    .aspectRatio(Brand.wordmarkFrame.size, contentMode: .fit)
            }
            .frame(height: 80)
            BrandWordmarkInLake().frame(width: 350, height: 120)
        }
        .padding(20)
        .background(colorScheme == .dark ? Color.black : .white)
    }
}
