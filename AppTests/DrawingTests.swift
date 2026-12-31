import MoneyCore
import SwiftUI
import Testing
import UIKit
@testable import Sip

/// A name that isn't in the asset catalog draws nothing and says nothing.
@MainActor
struct DrawingTests {
    // covers: NFR-BRD-002
    @Test(arguments: Drawing.allCases) func everySymbolHasItsLineAndItsBead(drawing: Drawing) {
        #expect(UIImage(named: "simge-\(drawing.rawValue)") != nil)
        #expect(UIImage(named: "simge-\(drawing.rawValue)-boncuk") != nil)
    }

    // covers: NFR-BRD-002
    @Test(arguments: SceneImage.Place.allCases) func everySceneIsThere(place: SceneImage.Place) {
        #expect(UIImage(named: "sahne-\(place.rawValue)") != nil)
    }

    /// The bank and the depth are measured from the surface: the bank ends on it, the depth starts under it.
    // covers: FR-LAK-002
    @Test(arguments: [0, 0.05, 0.3, 0.754, 1]) func theShoreLeavesTheSurfaceAlone(level: Double) {
        let lake = CGRect(x: 0, y: 0, width: 358, height: 220)
        let surface = WaterSurface.surface(at: level, line: 0, height: lake.height)
        let bank = Shore(part: .bank, level: level, line: 0).path(in: lake).boundingRect
        #expect(bank.isNull || (bank.minY >= 0 && abs(bank.maxY - surface) < 0.01))
        for part in [Shore.Part.depth, .bottom] {
            let depth = Shore(part: part, level: level, line: 0).path(in: lake).boundingRect
            #expect(depth.isNull || depth.minY > surface)
        }
    }
}
