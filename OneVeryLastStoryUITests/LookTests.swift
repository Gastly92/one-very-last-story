import XCTest

final class LookTests: XCTestCase {
  /// Paint the scene asks for a picture
  /// (the sample painter's) and shows it.
  @MainActor
  func testPaintsTheScene() {
    let app = App.start(screen: .look)
    app.button("Paint the scene").tap()
    XCTAssertTrue(
      app.images["scene"].appears()
    )
    XCTAssertTrue(
      app.button("Paint it again")
        .appears()
    )
  }

  /// Back while a picture is still being
  /// painted drops the request: the
  /// screen opens afresh, ready to ask
  /// again, with no picture.
  @MainActor
  func testBackWhilePainting() {
    let app = App.start(
      screen: .campaign,
      arguments: ["-slowPainter"]
    )
    let open = app.button("Look around")
    let paint = app.button("Paint the scene")
    // Look around is the story's last
    // row, under the suggestions: a
    // list builds it once scrolled to.
    app.swipeUp()
    open.tap()
    paint.tap()
    XCTAssertFalse(paint.isEnabled)
    app.navigationBars.buttons
      .firstMatch.tap()
    open.tap()
    XCTAssertTrue(paint.appears())
    XCTAssertTrue(paint.isEnabled)
    XCTAssertFalse(
      app.images["scene"].exists
    )
  }
}
