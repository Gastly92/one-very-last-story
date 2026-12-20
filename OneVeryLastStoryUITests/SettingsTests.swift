import XCTest

final class SettingsTests: XCTestCase {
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
