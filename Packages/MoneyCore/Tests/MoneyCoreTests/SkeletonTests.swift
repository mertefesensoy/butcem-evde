import Foundation
import Testing
import MoneyCore

@Test func appGroupHasTheGroupPrefix() {
    #expect(MoneyCore.appGroup.hasPrefix("group."))
}
