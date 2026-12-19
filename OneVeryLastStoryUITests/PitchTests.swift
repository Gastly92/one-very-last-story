import XCTest

final class PitchTests: XCTestCase {
  /// Begin writes the idea's opening (the
  /// sample writer titles it with the idea)
  /// and opens the new adventure.
  @MainActor
  func testBeginsFromAnIdea() {
    let app = App.start(screen: .pitchIdea)
    app.button("Begin").tap()
    let bar = app.bar("A stolen queen bee")
    XCTAssertTrue(bar.appears())
    XCTAssertTrue(
      app.button("Character").exists
    )
  }

  /// Signed in, the screen says once that
  /// ChatGPT plays on the player's plan
  /// before Begin can write.
  @MainActor
  func testPlanNotice() {
    let app = App.start(
      screen: .pitchPlanNotice
    )
    let carryOn = app.button("Continue")
    XCTAssertTrue(carryOn.appears())
    carryOn.tap()
    XCTAssertTrue(carryOn.disappears())
  }
}
