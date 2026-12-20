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
}
