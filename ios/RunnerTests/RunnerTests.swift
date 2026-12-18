import Foundation
import Testing

struct RunnerTests {

  @Test func developmentIdentity() {
    #expect(Bundle.main.bundleIdentifier == "dev.purerep.app")
    #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "PureRep")
  }

}
