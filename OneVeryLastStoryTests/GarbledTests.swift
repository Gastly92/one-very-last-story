@testable import OneVeryLastStory
import XCTest

/// Names and traps as a model garbles them.
final class GarbledTests: XCTestCase {
  /// A name loses what leaked into it, and
  /// is cut after a whole word.
  func testNames() {
    let names = [
      "lamp oil_bad_error: ": "lamp",
      "old tin": "old tin",
      "a_b": "a_b",
      " lamp": " lamp",
    ]
    for (sent, kept) in names {
      XCTAssertEqual(sent.spoken, kept)
      XCTAssertEqual(
        Stack(item: sent, count: 1)
          .tidy
          .item,
        kept
      )
    }
    XCTAssertEqual(
      "two cups of courage".cut(to: 16),
      "two cups of"
    )
    XCTAssertEqual(
      "two cups of".cut(to: 10),
      "two cups"
    )
    XCTAssertEqual(
      "twocups".cut(to: 4), "twoc"
    )
  }

  /// Only what's called a trap is one: a
  /// model gives a loaf of bread a die too.
  func testTraps() throws {
    let sent = """
      [{"item": "loaf", "count": 1, \
      "hidden": 2, "die": 4}, \
      {"item": "loaf", "count": 1, \
      "hidden": 2, "die": 4, \
      "trap": false}, \
      {"item": "wire", "count": 1, \
      "hidden": 2, "die": 4, \
      "trap": true}]
      """
    let things = try JSONDecoder().decode(
      [ToolThing].self, from: Data(sent.utf8)
    )
    XCTAssertEqual(
      things.map(\.secret?.die),
      [nil, nil, 4]
    )
  }
}
