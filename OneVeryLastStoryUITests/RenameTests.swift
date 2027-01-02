import XCTest

/// Renaming a story from the list.
final class RenameTests: XCTestCase {
  /// Rename offers the name there is; Save
  /// keeps it, and so does Cancel.
  @MainActor
  func testLongPressRenames() {
    let title = "The Watchtower"
    let app = App.show(.campaigns)
    let row = app.button(title)
    for answer in ["Save", "Cancel"] {
      app.menuItem(
        "Rename",
        on: row,
        ifTapped: app.pushed(title)
      )
      .tap()
      let alert = app.alerts["Rename story"]
      XCTAssertTrue(alert.appears())
      XCTAssertEqual(
        alert.textFields.firstMatch
          .value as? String,
        title
      )
      alert.buttons[answer].tap()
      XCTAssertTrue(alert.disappears())
      XCTAssertTrue(row.appears())
    }
  }
}
