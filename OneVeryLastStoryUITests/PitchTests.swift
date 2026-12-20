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

  /// Signed in, before any turn, the
  /// screen says once that writing an
  /// adventure uses the player's plan and
  /// sends their idea, before Begin can
  /// write.
  @MainActor
  func testPlanNotice() {
    let app = App.start(
      screen: .pitchPlanNotice
    )
    let carryOn = app.button("Continue")
    XCTAssertTrue(carryOn.appears())
    let says = NSPredicate(
      format: "label CONTAINS %@",
      "sends your idea"
    )
    XCTAssertTrue(
      app.staticTexts.matching(says)
        .firstMatch.exists
    )
    carryOn.tap()
    XCTAssertTrue(carryOn.disappears())
  }

  /// The idea typed so far outlasts the
  /// sheet: closed (say, to sign in under
  /// Settings) and opened again, it's
  /// still there.
  @MainActor
  func testKeepsTheIdea() {
    let app = App.start(screen: .campaigns)
    let idea = "A stolen queen bee"
    let field = app.descendants(
      matching: .any
    )
    .matching(identifier: "pitch")
    .firstMatch
    app.button("New adventure").tap()
    XCTAssertTrue(field.appears())
    XCTAssertEqual(
      field.value as? String, idea
    )
    app.button("Cancel").tap()
    XCTAssertTrue(field.disappears())
    app.button("New adventure").tap()
    XCTAssertTrue(field.appears())
    XCTAssertEqual(
      field.value as? String, idea
    )
  }

  /// Surprise me uses no idea: the writer
  /// comes up with one (the sample writer
  /// opens the sample) and it opens. An
  /// idea already typed stays for later.
  @MainActor
  func testSurprise() {
    let app = App.start(screen: .pitchIdea)
    app.button("Surprise me").tap()
    let bar = app.bar("The Watchtower")
    XCTAssertTrue(bar.appears())
    bar.buttons.firstMatch.tap()
    let field = app.descendants(
      matching: .any
    )
    .matching(identifier: "pitch")
    .firstMatch
    XCTAssertTrue(field.appears())
    XCTAssertEqual(
      field.value as? String,
      "A stolen queen bee"
    )
  }
}
