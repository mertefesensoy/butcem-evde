import Foundation
import Testing
@testable import Sip

// covers: FR-STO-002
@Test func theAppGroupIsReachable() {
    #expect(AppGroup.container != nil, "the build carries no app group entitlement, so widgets would have nothing to read")
}

@Test func theNameUnderTheIcon() {
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "Bütçem Evde")
    #expect(Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String == "Bütçem Evde")
    #expect(Bundle.main.bundleIdentifier == "com.mertefesensoy.butcemevde")
}
