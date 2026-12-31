import XCTest

/// After a death, the story waits for what
/// the player chooses.
final class CrossroadsTests: XCTestCase {
  /// Going on as a companion hands over
  /// their sheet and plays on.
  @MainActor
  func testGoesOn() {
    let app = App.show(.campaignFallen)
    let bram = app.button("As Bram")
    XCTAssertTrue(bram.appears())
    XCTAssertFalse(
      app.button("Send").exists
    )
    bram.tap()
    XCTAssertTrue(bram.disappears())
    app.button("Character").tap()
    XCTAssertTrue(app.bar("Bram").appears())
  }

  /// The end asks first.
  @MainActor
  func testEnds() {
    let app = App.show(.campaignFallen)
    app.swipeUp()
    let end = app.button(
      "End the story here"
    )
    end.tap()
    app.button("End it").tap()
    XCTAssertTrue(end.disappears())
  }
}
