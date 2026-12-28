import XCTest

/// The story's jump buttons where a row
/// is taller than the screen (a long
/// telling, large text).
final class LongStoryTests: XCTestCase {
  /// Static text containing `words`.
  @MainActor
  private func text(
    _ app: App,
    _ words: String
  ) -> XCUIElement {
    let has = NSPredicate(
      format: "label CONTAINS %@", words
    )
    return app.staticTexts
      .matching(has).firstMatch
  }

  /// With a first and a last paragraph
  /// each taller than the screen and no
  /// suggestions, down still ends under
  /// the story's footer, and up, past the
  /// player's two messages, at the
  /// story's first words.
  @MainActor
  func testJumpsInALongStory() {
    let app = App.show(.campaignLong)
    let latest = app.button("Latest")
    latest.tap()
    let footer = text(
      app, "story has ended"
    )
    XCTAssertTrue(footer.appears())
    XCTAssertLessThanOrEqual(
      footer.frame.maxY, latest.frame.minY
    )
    let previous = app.button(
      "Previous message"
    )
    for _ in 1...3 {
      previous.tap()
    }
    let opening = text(app, "Rain drums")
    XCTAssertTrue(opening.appears())
    let bar = app.navigationBars.firstMatch
    XCTAssertGreaterThanOrEqual(
      opening.frame.minY,
      bar.frame.maxY - 1
    )
    XCTAssertLessThan(
      opening.frame.minY, latest.frame.minY
    )
  }
}
