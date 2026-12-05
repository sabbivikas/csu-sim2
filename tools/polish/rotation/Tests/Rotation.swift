import XCTest
final class Rotation: XCTestCase {
  func testLandscape() { XCUIDevice.shared.orientation = .landscapeLeft; sleep(2) }
  func testTwoFingerGesture() {
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    safari.activate()
    safari.pinch(withScale: 1.7, velocity: 0.8)
  }
  func testPortrait() { XCUIDevice.shared.orientation = .portrait; sleep(2) }
}
