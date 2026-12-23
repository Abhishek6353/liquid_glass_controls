import Flutter
import XCTest
@testable import liquid_glass_controls

class RunnerTests: XCTestCase {
    func testGlassAvailability() {
        let plugin = LiquidGlassControlsPlugin()
        plugin.handle(FlutterMethodCall(methodName: "supportsGlass", arguments: nil)) { result in
            if #available(iOS 26, *) { XCTAssertEqual(result as? Bool, true) }
            else { XCTAssertEqual(result as? Bool, false) }
        }
    }
}
