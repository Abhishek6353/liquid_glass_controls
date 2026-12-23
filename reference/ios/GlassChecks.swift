import XCTest

final class GlassChecks: XCTestCase {
  @MainActor func testNativeInputs() throws {
    let app = XCUIApplication(bundleIdentifier: "dev.glasscontrols.liquidGlassControlsExample")
    app.launch()
    defer { app.terminate() }
    XCTAssertTrue(app.buttons["Play"].firstMatch.waitForExistence(timeout: 12))
    let origin = app.coordinate(withNormalizedOffset: .zero)
    func point(_ x: Double, _ y: Double) -> XCUICoordinate {
      origin.withOffset(CGVector(dx: x, dy: y))
    }
    point(201, 800).tap()
    let toggle = app.switches["Notifications"].firstMatch
    guard toggle.waitForExistence(timeout: 10) else {
      return XCTFail("Missing notifications toggle")
    }
    func shot(_ name: String) {
      usleep(650000)
      let a = XCTAttachment(screenshot: app.screenshot())
      a.name = "test-" + name
      a.lifetime = .keepAlways
      add(a)
    }
    shot("before")
    XCTAssertEqual(toggle.value as? String, "1")
    toggle.tap()
    shot("off")
    XCTAssertEqual(toggle.value as? String, "0")
    toggle.tap()
    shot("on")
    XCTAssertEqual(toggle.value as? String, "1")
    let slider = app.sliders["Volume"].firstMatch
    guard slider.waitForExistence(timeout: 8) else {
      return XCTFail("Missing volume slider")
    }
    let initialVolume = slider.value as? String
    point(189, 420).press(forDuration: 0.35, thenDragTo: point(282, 420))
    shot("volume")
    XCTAssertNotEqual(slider.value as? String, initialVolume)
  }

  @MainActor func testGallery() throws {
    func inspect(_ app: XCUIApplication, _ prefix: String) {
      app.launch()
      defer { app.terminate() }
      let origin = app.coordinate(withNormalizedOffset: .zero)
      func point(_ x: Double, _ y: Double) -> XCUICoordinate {
        origin.withOffset(CGVector(dx: x, dy: y))
      }
      func tap(_ x: Double, _ y: Double) {
        point(x, y).tap()
        usleep(500000)
      }
      func label(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", text))
          .firstMatch
      }
      func wait(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(
          element.waitForExistence(timeout: 10), "Missing \(element)", file: file, line: line)
      }
      func button(_ text: String) {
        let target = app.buttons[text].firstMatch
        wait(target)
        if target.exists { target.tap() }
      }
      func shot(_ name: String, after element: XCUIElement? = nil) {
        if let element { wait(element) }
        // Wait until the system transition finishes, including the native
        // subviews inserted one frame after Flutter selects a destination.
        usleep(450000)
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = prefix + "-" + name
        a.lifetime = .keepAlways
        add(a)
      }
      let reference = prefix == "reference"
      shot("showcase", after: app.buttons["Play"].firstMatch)
      func playback(_ name: String) {
        button("Play")
        shot(name, after: label("Moving through the gallery"))
        button("Pause")
        wait(label("Scroll the photos or press play."))
      }
      playback("playing")
      if !reference {
        tap(43, 643)
        tap(358, 643)
        shot("collapsed", after: app.buttons["Expand"].firstMatch)
        tap(167, 89)
        playback("shader")
        tap(270, 89)
        playback("blur")
        tap(68, 89)
      }

      tap(201, reference ? 808 : 800)
      wait(app.switches.firstMatch)
      shot("controls", after: app.buttons["Prominent"].firstMatch)
      if !reference {
        button("Standard")
        tap(323, 367)
        tap(318, 484)
        shot(
          "changed",
          after: app.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "1 action"))
            .firstMatch)
        tap(309, 607)
        shot("picker", after: label("Balanced"))
        tap(18, 236)
        XCTAssertTrue(label("Balanced").waitForNonExistence(timeout: 8))
      }
      tap(reference ? 289 : 322, reference ? 811 : 800)
      shot("overlays", after: app.buttons["Open menu"].firstMatch)
      button("Open menu")
      shot("menu", after: label("Share"))
      tap(16, 723)
      XCTAssertTrue(label("Share").waitForNonExistence(timeout: 8))

      button("Popover")
      shot("popover", after: label("Photo details"))
      tap(18, 723)
      XCTAssertTrue(label("Photo details").waitForNonExistence(timeout: 8))
      button("Bottom sheet")
      shot("sheet", after: label("Photo details"))
      point(195, 470).press(forDuration: 0.1, thenDragTo: point(195, 844))
      XCTAssertTrue(label("Photo details").waitForNonExistence(timeout: 8))
      button("Alert")
      shot("alert", after: app.alerts.firstMatch)
      if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons.firstMatch.tap() }
    }
    print("START_GALLERY")
    inspect(
      XCUIApplication(bundleIdentifier: "dev.glasscontrols.liquidGlassControlsExample"), "flutter")
    inspect(XCUIApplication(bundleIdentifier: "dev.glasscontrols.GlassReference"), "reference")
    print("END_GALLERY")
  }
}
