import XCTest

final class GlassChecks: XCTestCase {
  // Use the same gestures on a standalone SwiftUI view and its Flutter host.
  @MainActor func testSwitchTargetsAndMenus() throws {
    for reference in [false, true] {
      let app = XCUIApplication(
        bundleIdentifier: reference
          ? "dev.glasscontrols.GlassReference" : "dev.glasscontrols.liquidGlassControlsExample")
      app.launch()
      defer { app.terminate() }
      let prefix = reference ? "reference" : "flutter"
      func capture(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = prefix + "-" + name
        a.lifetime = .keepAlways
        add(a)
      }
      func named(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label))
          .firstMatch
      }
      guard named("Play").waitForExistence(timeout: 14) else {
        return XCTFail("Showcase did not load")
      }
      named("Dark mode").tap()
      XCTAssertTrue(named("Light mode").waitForExistence(timeout: 8))
      usleep(650000)
      capture("dark")
      named("Controls").tap()
      let toggle = app.switches["Notifications"].firstMatch
      guard toggle.waitForExistence(timeout: 10) else {
        return XCTFail("Missing notifications switch")
      }
      usleep(650000)
      capture("dark-controls")
      // A Form exposes the entire row as a switch, plus the actual thumb
      // control. Locate the 63-point track before tapping either edge.
      let tracks = app.switches.allElementsBoundByIndex.filter {
        (55...70).contains($0.frame.width) && abs($0.frame.midY - toggle.frame.midY) <= 5
      }
      guard let track = tracks.last else {
        return XCTFail("No switch track found at \(toggle.frame)")
      }
      let trackFrame = track.frame
      for x: CGFloat in [0.2, 0.2, 0.8, 0.8] {
        let value = toggle.value as? String
        let next = value == "1" ? "0" : "1"
        app.coordinate(withNormalizedOffset: .zero).withOffset(
          CGVector(dx: trackFrame.minX + x * trackFrame.width, dy: trackFrame.midY)
        ).tap()
        let check = XCTNSPredicateExpectation(
          predicate: NSPredicate(format: "value == %@", next), object: toggle)
        XCTAssertEqual(
          XCTWaiter.wait(for: [check], timeout: 4), .completed,
          "\(prefix) failed the tap at \(x)")
      }
      XCTAssertEqual(toggle.value as? String, "1")
      named("Overlays").tap()
      let context = named("Touch and hold")
      guard context.waitForExistence(timeout: 10) else { return XCTFail("Missing context menu") }
      context.press(forDuration: 1.2)
      guard named("Share").waitForExistence(timeout: 6) else { return XCTFail("Menu did not open") }
      XCTAssertFalse(named("Share").isEnabled)
      capture("context")
      named("Save").tap()
      XCTAssertTrue(named("Share").waitForNonExistence(timeout: 6))
      XCTAssertTrue(named(reference ? "Save" : "Saved").waitForExistence(timeout: 8))
    }
  }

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
        // XCTest can scroll a platform view while the photo list is moving
        // and report a hit point of (-1, -1). Tap the visible button center.
        func transport(_ title: String) {
          let target = app.buttons[title].firstMatch
          guard target.waitForExistence(timeout: 10) else {
            return XCTFail("Missing \(title) during \(name)")
          }
          let frame = target.frame
          guard !frame.isEmpty && app.frame.contains(frame) else {
            return XCTFail("Invalid \(title) frame \(frame) during \(name)")
          }
          point(frame.midX, frame.midY).tap()
        }
        transport("Play")
        shot(name, after: label("Moving through the gallery"))
        transport("Pause")
        wait(label("Scroll the photos or press play."))
        wait(app.buttons["Play"].firstMatch)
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
      wait(app.switches["Notifications"].firstMatch)
      shot("controls", after: app.buttons["Prominent"].firstMatch)
      if !reference {
        button("Standard")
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
