import XCTest

final class Rotation: XCTestCase {
  func testLandscape() {
    XCUIDevice.shared.orientation = .landscapeLeft
    sleep(2)
  }

  func testPortrait() {
    XCUIDevice.shared.orientation = .portrait
    sleep(2)
  }

  func testTwoFingerLandscape() {
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    safari.activate()
    XCUIDevice.shared.orientation = .landscapeLeft
    let surface = safari.descendants(matching: .any).matching(identifier: "Game touch surface").firstMatch
    XCTAssertTrue(surface.waitForExistence(timeout: 12))
    surface.pinch(withScale: 4.0, velocity: 1.0)
    surface.rotate(.pi / 2, withVelocity: 1.0)
  }
}
