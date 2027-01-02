@testable import OneVeryLastStory
import XCTest

/// Things going into spots and out of them,
/// in the order it happens, with what their
/// own giver knew of them.
@MainActor
final class HandingTests: XCTestCase {
  private let kit = PlaceKit()
  private let lamp = "lamp"

  /// Five ropes on the shelf that aren't the
  /// character's, one they carry, and a lamp
  /// each, theirs full and Bram's empty.
  private func ready() throws -> Save {
    try kit.save().applying([
      put("rope", "Shelf", 5),
      .add(item: "rope", count: 1),
      .add(item: lamp, count: 1),
      .detail(
        item: lamp, Detail(note: "Full.")
      ),
      put(lamp, "Bram"),
      .ally(
        "Bram",
        .detail(
          item: lamp,
          Detail(note: "Empty.", weight: 2)
        )
      ),
    ])
  }

  private func put(
    _ item: String,
    _ who: String,
    _ count: Int = 1
  ) -> Effect {
    .ally(
      who, .add(item: item, count: count)
    )
  }

  private func take(
    _ item: String,
    _ who: String,
    _ count: Int = 1
  ) -> Effect {
    .ally(
      who, .use(item: item, count: count)
    )
  }

  private func stage(
    _ action: String,
    _ effects: [Effect]
  ) -> Step {
    .stage(action: action, effects: effects)
  }

  /// Left and taken back in one turn, in one
  /// change or two, whatever the order its
  /// sides are listed in: nothing is left.
  func testTakenBack() async throws {
    let leave: [Effect] = [
      .use(item: "rope", count: 1),
      put("rope", "Shelf"),
    ]
    let back: [Effect] = [
      take("rope", "Shelf"),
      .add(item: "rope", count: 1),
    ]
    let turns = [
      [stage("a", leave), stage("b", back)],
      [stage("a", leave + back)],
      [
        stage(
          "a",
          [leave[0], back[1]]
            + [leave[1], back[0]]
        ),
      ],
    ]
    for steps in turns {
      let save = try await kit.play(
        steps, on: try ready()
      )
      XCTAssertEqual(save.shelves, [])
      XCTAssertEqual(
        save.items.first {
          $0.item == "rope"
        }?.count,
        1
      )
    }
    let kept = try await kit.play(
      [stage("a", leave)], on: try ready()
    )
    XCTAssertEqual(
      kept.shelves.map(\.stack.count), [1]
    )
  }

  /// A thing used up, and others like it in
  /// a spot by another change, aren't one
  /// hand-over.
  func testUsedUp() async throws {
    let save = try await kit.play(
      [
        stage(
          "burn",
          [.use(item: "rope", count: 1)]
        ),
        stage(
          "see", [put("rope", "Coffin")]
        ),
      ],
      on: try ready()
    )
    XCTAssertEqual(save.shelves, [])
  }

  /// What's known goes with the giver's own
  /// thing, as it was told in this turn, and
  /// comes back to whoever takes it.
  func testWhose() async throws {
    var save = try await kit.play(
      [
        stage(
          "tell",
          [
            .ally(
              "Bram",
              .detail(
                item: lamp,
                Detail(note: "Dented.")
              )
            ),
          ]
        ),
        // The spot's side first.
        stage(
          "leave",
          [
            put(lamp, "Shelf"),
            take(lamp, "Bram"),
          ]
        ),
      ],
      on: try ready()
    )
    let left = try XCTUnwrap(
      save.shelves.first?.stack
    )
    XCTAssertEqual(
      left.detail,
      Detail(note: "Dented.", weight: 2)
    )
    save = try await kit.play(
      [
        stage(
          "take",
          [
            take(lamp, "Shelf"),
            put(lamp, "Bram"),
          ]
        ),
      ],
      on: save
    )
    XCTAssertEqual(
      save.party[0].items.last?.detail,
      left.detail
    )
    XCTAssertEqual(
      save.items.last?.note, "Full."
    )
  }

  /// Moved from one spot to others, only
  /// what the character had left counts, and
  /// once, whichever side is listed first.
  func testMoved() throws {
    let start = try ready().handing([
      .use(item: "rope", count: 1),
      put("rope", "Shelf"),
    ])
    let from = take("rope", "Shelf", 4)
    let into = [
      put("rope", "Coffin", 2),
      put("rope", "Altar", 2),
    ]
    for moves in [
      [from] + into,
      into + [from],
      [into[0], from, into[1]],
    ] {
      let save = try start.handing(moves)
      XCTAssertEqual(
        save.shelves.map(\.spot), ["Coffin"]
      )
      XCTAssertEqual(
        save.shelves.map(\.stack.count), [1]
      )
    }
  }

  /// Things whose names differ only by a
  /// capital are kept apart, as the ledger
  /// keeps them, on both sides.
  func testSpelling() throws {
    let start = try ready().applying([
      put("Lamp", "Shelf"),
      .ally(
        "Shelf",
        .detail(
          item: "Lamp", Detail(note: "Lead.")
        )
      ),
    ])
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
}
