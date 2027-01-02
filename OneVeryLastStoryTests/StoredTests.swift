@testable import OneVeryLastStory
import XCTest

/// What the character leaves in places: it
/// stays there, known to be theirs, and the
/// place is never forgotten nor taken for
/// someone.
@MainActor
final class StoredTests: XCTestCase {
  private let kit = PlaceKit()

  /// Leaves `count` of `item` in `spot`.
  private func leaving(
    _ item: String,
    _ spot: String,
    _ count: Int = 1
  ) -> Step {
    .stage(
      action: "leave",
      effects: [
        .use(item: item, count: count),
        .ally(
          spot,
          .add(item: item, count: count)
        ),
      ]
    )
  }

  /// The crypt, with a noted coil of rope to
  /// leave there.
  private func ready() throws -> Save {
    try kit.save().applying([
      .add(item: "rope", count: 3),
      .detail(
        item: "rope",
        Detail(note: "Wet.", weight: 4)
      ),
    ])
  }

  /// A thing left in a spot keeps what's
  /// known of it, is listed by place and
  /// spot, and comes back as it was.
  func testThereAndBack() async throws {
    var save = try await kit.play(
      [leaving("rope", "Shelf", 2)],
      on: try ready()
    )
    let store = try XCTUnwrap(
      save.stores.first
    )
    XCTAssertEqual(save.stores.count, 1)
    XCTAssertEqual(store.id, "crypt")
    let shelf = store.shelves[0]
    XCTAssertEqual(
      shelf.id, "Crypt/Shelf/rope"
    )
    XCTAssertEqual(shelf.row.count, 2)
    XCTAssertEqual(shelf.row.place, "Shelf")
    XCTAssertEqual(shelf.row.note, "Wet.")
    XCTAssertEqual(
      ChatGPT.stored(save),
      "Left elsewhere: nothing"
    )
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
    // All of it in hand again, and noted.
    save.items.removeAll {
      $0.item == "rope"
    }
    save = try await kit.play(
      [
        .stage(
          action: "take",
          effects: kit.taking(
            "rope", "Shelf", 1
          )
        ),
      ],
      on: save
    )
    XCTAssertEqual(
      save.items.last?.note, "Wet."
    )
    XCTAssertEqual(
      save.shelves.map(\.stack.count), [1]
    )
  }

  /// What was there already isn't the
  /// character's.
  func testNotTheirs() async throws {
    let save = try await kit.play(
      [
        .stage(
          action: "see",
          effects: [
            .ally(
              "Shelf",
              .add(item: "jar", count: 1)
            ),
          ]
        ),
      ],
      on: try ready()
    )
    XCTAssertEqual(save.shelves, [])
    XCTAssertEqual(save.stores, [])
  }

  /// Things can be left in a place itself,
  /// by a companion too, and the narrator
  /// is told of them once it's elsewhere.
  func testInThePlace() async throws {
    let lent = try ready().applying([
      .use(item: "rope", count: 3),
      .ally(
        "Bram", .add(item: "rope", count: 3)
      ),
    ])
    var save = try await kit.play(
      [
        .stage(
          action: "leave",
          effects: [
            .ally(
              "Bram",
              .use(item: "rope", count: 1)
            ),
            .ally(
              "crypt",
              .add(item: "rope", count: 1)
            ),
          ]
        ),
      ],
      on: lent
    )
    let shelf = try XCTUnwrap(
      save.shelves.first
    )
    XCTAssertEqual(shelf.spot, "Crypt")
    XCTAssertNil(shelf.row.place)
    XCTAssertFalse(save.isAlly("Crypt"))
    save.world.lose("the Moor")
    XCTAssertEqual(
      ChatGPT.stored(save),
      "Left elsewhere: rope ×1 "
        + "(Crypt, Crypt)"
    )
  }

  /// A place that isn't made yet is made
  /// before a thing is left in it. Whoever
  /// comes in with the change isn't taken
  /// for a place.
  func testMadeFirst() async throws {
    var start = try ready()
    start.world = World()
    let table = PlaceTable([
      [Made(place: PlaceKit.crypt)],
    ])
    let save = try await kit.play(
      [leaving("rope", "Coffin")],
      on: start,
      table
    )
    XCTAssertEqual(
      save.shelves.map(\.spot), ["Coffin"]
    )
    let gift = Trade.add(
      item: "rope", count: 1
    )
    XCTAssertTrue(
      start.isLeaving([.ally("Mara", gift)])
    )
    let met: [Effect] = [
      .join("Ivo"),
      .enter(Newcomer(name: "Mara")),
      .use(item: "rope", count: 1),
      .ally("mara", gift),
      .ally("Ivo", gift),
    ]
    XCTAssertFalse(start.isLeaving(met))
  }

  /// A place that holds the character's
  /// things is never let go of; others are,
  /// past the most kept.
  func testNeverForgotten() async throws {
    var save = try await kit.play(
      [leaving("rope", "Shelf")],
      on: try ready()
    )
    for number in 0...(World.known + 2) {
      var room = PlaceKit.cave
      room.name = "Cave \(number)"
      save = try save.applying([
        .place(.laid(room)),
        .place(.settled(room.name)),
      ])
    }
    XCTAssertTrue(save.world.knows("Crypt"))
    XCTAssertFalse(
      save.world.knows("Cave 0")
    )
  }

  /// A place or a spot neither joins nor
  /// comes in, and a stranger isn't given
  /// things.
  func testNotSomeone() throws {
    let save = try ready()
    let refused: [(Effect, LedgerError)] = [
      (.join("Crypt"), .notSomeone("Crypt")),
      (.join("shelf"), .notSomeone("shelf")),
      (
        .enter(Newcomer(name: "Coffin")),
        .notSomeone("Coffin")
      ),
      (
        .ally(
          "Roof",
          .add(item: "rope", count: 1)
        ),
        .stranger("Roof")
      ),
    ]
    for (effect, error) in refused {
      XCTAssertThrowsError(
        try save.applying([effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, error
        )
      }
      let told = Refused(
        error, call: "change", effects: []
      )
      XCTAssertTrue(
        told.note.contains("`enter`")
      )
    }
  }
}
