@testable import OneVeryLastStory
import XCTest

/// Things whose names differ only by a
/// capital, going into spots and out.
final class SpellingTests: XCTestCase {
  private let lamp = "lamp"

  private func put(
    _ item: String,
    _ who: String
  ) -> Effect {
    .ally(who, .add(item: item, count: 1))
  }

  private func take(
    _ item: String,
    _ who: String
  ) -> Effect {
    .ally(who, .use(item: item, count: 1))
  }

  /// A "Lamp" on the shelf that isn't the
  /// character's, who has a "lamp".
  private func shelf() throws -> Save {
    try PlaceKit().save().applying([
      put("Lamp", "Shelf"),
      .ally(
        "Shelf",
        .detail(
          item: "Lamp", Detail(note: "Lead.")
        )
      ),
      .add(item: lamp, count: 1),
      .detail(
        item: lamp, Detail(note: "Full.")
      ),
    ])
  }

  /// Things whose names differ only by a
  /// capital are kept apart, as the ledger
  /// keeps them, on both sides.
  func testSpelling() throws {
    let start = try shelf()
    var save = try start.handing([
      .use(item: lamp, count: 1),
      put(lamp, "Shelf"),
    ])
    XCTAssertEqual(
      save.shelves.map(\.stack.item), [lamp]
    )
    XCTAssertEqual(
      save.shelves.map(\.stack.note),
      ["Full."]
    )
    save = try save.applying([
      .add(item: "Lamp", count: 1),
    ])
    save = try save.handing([
      take(lamp, "Shelf"),
      .add(item: lamp, count: 1),
    ])
    XCTAssertEqual(save.shelves, [])
    XCTAssertEqual(
      save.items.suffix(2).map(\.note),
      [nil, "Full."]
    )
    XCTAssertNil(Effect.hurt(1).thing)
  }

  /// Both handed over in one change,
  /// whatever the order they're listed in,
  /// each goes with its own name; a name
  /// spelled another way goes with what's
  /// left over.
  func testTwoSpellings() throws {
    let start = try shelf().handing([
      .use(item: lamp, count: 1),
      put(lamp, "Shelf"),
    ])
    let both = [
      take("Lamp", "Shelf"),
      take(lamp, "Shelf"),
    ]
    let held = try start.handing(
      both + [
        .add(item: lamp, count: 1),
        .add(item: "Lamp", count: 1),
      ]
    )
    XCTAssertEqual(
      held.items.suffix(2).map(\.note),
      ["Full.", "Lead."]
    )
    let moved = try start.handing(
      both + [
        put(lamp, "Altar"),
        put("Lamp", "Altar"),
      ]
    )
    XCTAssertEqual(
      moved.shelves.map(\.stack.item), [lamp]
    )
    let renamed = try start.handing(
      both + [
        put("LAMP", "Altar"),
        put("Lamp", "Altar"),
      ]
    )
    XCTAssertEqual(
      renamed.shelves.map(\.stack.item),
      ["LAMP"]
    )
  }
}
