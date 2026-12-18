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

  /// The model picker offers the plan's
  /// models and keeps the pick.
  @MainActor
  func testPickModel() {
    continueAfterFailure = false
    let app = App.start(
      screen: .settingsSignedIn
    )
    let model = app.buttons.matching(
      NSPredicate(
        format: "label BEGINSWITH %@",
        "Model"
      )
    )
    .firstMatch
    XCTAssertTrue(model.appears())
    XCTAssertTrue(
      shown(model).contains("Sample Model")
    )
    model.tap()
    let mini = app.buttons["Sample Mini"]
    XCTAssertTrue(mini.appears())
    mini.tap()
    XCTAssertTrue(mini.disappears())
    XCTAssertTrue(
      shown(model).contains("Sample Mini")
    )
  }

  /// What a control shows: its label and
  /// value.
  @MainActor
  private func shown(
    _ control: XCUIElement
  ) -> String {
    let value = control.value as? String
    return control.label + (value ?? "")
  }
}
