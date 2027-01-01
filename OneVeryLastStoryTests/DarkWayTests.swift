@testable import OneVeryLastStory
import XCTest

/// A way back that the Joker made darker.
@MainActor
final class DarkWayTests: XCTestCase {
  private let lives = LivesKit()

  /// It's easier or nearer, the same way
  /// otherwise, and costs more for good.
  func testDarkened() throws {
    let way = lives.way
    let dark = try XCTUnwrap(
      way.darkened(by: lives.offer)
    )
    XCTAssertEqual(
      dark.things,
      [Stack(item: "moonflower", count: 1)]
    )
    XCTAssertEqual(dark.minutes, 600)
    XCTAssertEqual(dark.weakens, "archery")
    XCTAssertTrue(dark.isDark)
    var other = lives.offer
    other.weakens = "Grit"
    other.minutes = 900
    let longer = way.darkened(by: other)
    XCTAssertEqual(longer?.weakens, "Grit")
    XCTAssertEqual(longer?.minutes, 900)
    var more = lives.offer
    more.things[0].count = 3
    var same = lives.offer
    same.mark = "cold hands"
    var blank = lives.offer
    blank.mark = ""
    var harder = way
    harder.mark = "His"
    harder.minutes = 60
    for bad in [more, same, blank, harder] {
      XCTAssertNil(way.darkened(by: bad))
    }
  }

  /// What it leaves weighs twice as much.
  func testCosts() throws {
    for (weakens, skill, grit) in [
      ("archery", -1, 6), ("Grit", 3, 3),
    ] {
      var way = lives.way
      way.isDark = true
      way.weakens = weakens
      var save = lives.mourning(way)
      _ = try save.take(.seek("Bram"))
      try save.apply(.back("Mara"))
      save.log = [JokerKit().entry()]
      save.reckon(
        Ending(
          text: [], suggestions: [], scene: 0
        ),
        after: Pending(
          id: "", start: 0, message: ""
        )
      )
      XCTAssertEqual(
        save.traits[0].bonus, skill
      )
      XCTAssertEqual(
        save.layers.last?.full, grit
      )
    }
  }
}
