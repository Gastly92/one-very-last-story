import XCTest

final class SettingsTests: XCTestCase {
  /// The inner switch's frame bounds
  /// the track used for the drag.
  @MainActor
  private func reminderSwitch(
    _ app: App
  ) -> XCUIElement {
    app.switches["Daily reminder"]
      .switches.firstMatch
  }

  @MainActor
  func testReminderTimeShowsWhenOn() {
    continueAfterFailure = false
    let app = App.start(
      screen: .settings
    )
    let wheel = app.pickerWheels.firstMatch
    XCTAssertFalse(wheel.exists)
    let toggle = reminderSwitch(app)
    XCTAssertEqual(
      toggle.value as? String, "0"
    )
    // After tap(), CI saw no picker
    // (runs 46771523938 and 46890722992).
    // In the latter, the switch was off
    // after a tap at its center. Slide
    // the thumb across the track instead.
    let start = toggle.coordinate(
      withNormalizedOffset:
        CGVector(dx: 0.25, dy: 0.5)
    )
    let end = toggle.coordinate(
      withNormalizedOffset:
        CGVector(dx: 0.75, dy: 0.5)
    )
    start.press(
      forDuration: 0.1, thenDragTo: end
    )
    XCTAssertEqual(
      toggle.value as? String, "1"
    )
    XCTAssertTrue(wheel.appears())
    wheel.adjust(toPickerWheelValue: "10")
  }

  /// Sign in opens ChatGPT's page through
  /// the system's sign-in prompt; closing
  /// it leaves Settings as it was.
  @MainActor
  func testSignInOpensChatGPT() {
    continueAfterFailure = false
    let app = App.start(screen: .settings)
    let signIn = app.button(
      "Sign in with ChatGPT"
    )
    XCTAssertTrue(signIn.appears())
    signIn.tap()
    let system = XCUIApplication(
      bundleIdentifier:
        "com.apple.springboard"
    )
    let cancel = system.buttons["Cancel"]
    XCTAssertTrue(cancel.appears(within: 10))
    cancel.tap()
    XCTAssertTrue(signIn.appears())
    let failed = app.text(
      "Couldn’t sign in with ChatGPT. Try "
        + "again."
    )
    XCTAssertFalse(failed.exists)
  }

  /// Sign Out leaves the sign-in button;
  /// offline, ChatGPT can't confirm it.
  @MainActor
  func testSignOut() {
    continueAfterFailure = false
    let app = App.start(
      screen: .settingsSignedIn
    )
    XCTAssertTrue(
      app.switches["Live narrator"].appears()
    )
    app.button("Sign Out").tap()
    XCTAssertTrue(
      app.button("Sign in with ChatGPT")
        .appears()
    )
    XCTAssertTrue(
      app.staticTexts.matching(
        NSPredicate(
          format: "label BEGINSWITH %@",
          "Signed out on this iPhone"
        )
      )
      .firstMatch
      .appears()
    )
  }

  /// Turning the live narrator on asks
  /// first; Cancel leaves it off.
  @MainActor
  func testLiveAsksFirst() {
    continueAfterFailure = false
    let app = App.start(
      screen: .settingsSignedIn
    )
    let live = app.switches["Live narrator"]
      .switches.firstMatch
    XCTAssertTrue(live.appears())
    slide(live, from: 0.75, to: 0.25)
    XCTAssertEqual(
      live.value as? String, "0"
    )
    let ask = app.alerts[
      "Use your ChatGPT plan for turns?"
    ]
    slide(live, from: 0.25, to: 0.75)
    XCTAssertTrue(ask.appears())
    ask.buttons["Cancel"].tap()
    XCTAssertTrue(ask.disappears())
    XCTAssertEqual(
      live.value as? String, "0"
    )
    slide(live, from: 0.25, to: 0.75)
    XCTAssertTrue(ask.appears())
    ask.buttons["Turn On"].tap()
    XCTAssertTrue(ask.disappears())
    XCTAssertEqual(
      live.value as? String, "1"
    )
  }

  /// Slides `toggle`'s thumb across its
  /// track (taps proved unreliable).
  @MainActor
  private func slide(
    _ toggle: XCUIElement,
    from start: CGFloat,
    to end: CGFloat
  ) {
    let first = toggle.coordinate(
      withNormalizedOffset:
        CGVector(dx: start, dy: 0.5)
    )
    let last = toggle.coordinate(
      withNormalizedOffset:
        CGVector(dx: end, dy: 0.5)
    )
    first.press(
      forDuration: 0.1, thenDragTo: last
    )
  }
}
