@testable import OneVeryLastStory
import XCTest

/// A spot and a person of one name.
@MainActor
final class NamesakeTests: XCTestCase {
  private let kit = PlaceKit()

  /// The crypt with an urn that hides a
  /// ring, and someone called Urn with a
  /// key, away or not.
  private func twins(
    isAway: Bool
  ) throws -> Save {
    var place = PlaceKit.crypt
    place.spots = [
      PlaceKit.spot("Urn", [PlaceKit.ring]),
    ]
    var save = try kit.save(in: place)
    var one = Companion(
      name: "Urn",
      items: [Stack(item: "coin", count: 1)]
    )
    one.layers = [Layer("Grit", 4)]
    one.secrets = [
      Secret(
        stack: Stack(item: "key", count: 1),
        target: 2
      ),
    ]
    one.isAway = isAway
    save.others = [one]
    return save
  }

  /// A spot and a person of one name: a
  /// search is of the one that was meant,
  /// and what's taken comes from whichever
  /// has it.
  func testNamesakes() async throws {
    for isAway in [true, false] {
      let first = try twins(isAway: isAway)
      let save = try await kit.play(
        [
          kit.search("Urn"),
          .stage(
            action: "take",
            effects: kit.taking(
              "ring", "Urn"
            )
          ),
        ],
        on: first,
        PlaceTable(reads: [
          .changes(
            [.add(item: "ring", count: 1)],
            evidence: ""
          ),
        ]),
        [12]
      )
      XCTAssertEqual(
        save.log[0].rolls.map(
          \.search?.things
        ),
        ["ring"]
      )
      XCTAssertEqual(
        save.count(of: "ring"), 1
      )
      let urn = try XCTUnwrap(
        save.world.here?.spots[0]
      )
      XCTAssertEqual(urn.searched, 1)
      XCTAssertEqual(urn.secrets, [])
      XCTAssertEqual(urn.items, [])
      XCTAssertEqual(
        save.others, first.others
      )
    }
  }

  /// Found in the spot, a thing isn't had by
  /// the person of that name, or anyone,
  /// until it's taken from the spot.
  func testNotGiven() async throws {
    let gain = Effect.add(
      item: "ring", count: 1
    )
    let gift = Effect.ally(
      "Urn", .add(item: "ring", count: 1)
    )
    for effect in [gain, gift] {
      let first = try twins(isAway: false)
      let save = try await kit.play(
        [
          kit.search("Urn"),
          .stage(
            action: "a", effects: [effect]
          ),
        ],
        on: first,
        PlaceTable(),
        [12]
      )
      XCTAssertEqual(
        save.log[0].mark?.refused, 1
      )
      XCTAssertEqual(
        save.count(of: "ring"), 0
      )
      XCTAssertEqual(
        save.others, first.others
      )
      XCTAssertEqual(
        save.world.here?.spots[0].items
          .map(\.item),
        ["ring"]
      )
    }
  }

  /// The spot with a trap and a coin, like
  /// the person's, beside an altar with one.
  private func trapped() throws -> Save {
    var save = try twins(isAway: false)
    save.world.places[0].spots[0].secrets = [
      PlaceKit.needle,
    ]
    save.world.places[0].spots[0].items = [
      Stack(item: "coin", count: 1),
    ]
    save.world.places[0].spots.append(
      PlaceKit.crypt.spots[1]
    )
    return save
  }

  private var coin: Effect {
    .ally(
      "Urn", .use(item: "coin", count: 1)
    )
  }

  /// Once the person's is gone, the next is
  /// the spot's, within a change too: its
  /// trap goes off, and it counts as one of
  /// the spots taken from.
  func testRunsOut() async throws {
    let save = try await kit.play(
      [
        .stage(
          action: "both",
          effects: [
            coin,
            coin,
            .ally(
              "Altar",
              .use(item: "candle", count: 1)
            ),
          ]
        ),
        .stage(
          action: "a", effects: [coin, coin]
        ),
      ],
      on: try trapped(),
      harm: [1, 1]
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertEqual(
      save.log[0].hits?.map(\.what),
      ["needle"]
    )
    XCTAssertEqual(
      save.world.here?.spots[0].items, []
    )
  }

  /// One already caught can't get at the
  /// spot that way.
  func testRunsOutCaught() async throws {
    let save = try await kit.play(
      [
        .stage(
          action: "a",
          effects: [
            .ally(
              "Altar",
              .use(item: "candle", count: 1)
            ),
          ]
        ),
        .stage(
          action: "b", effects: [coin, coin]
        ),
      ],
      on: try trapped(),
      harm: [1, 1]
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertEqual(
      save.log[0].hits?.count, 1
    )
    XCTAssertEqual(
      save.world.here?.spots[0].secrets,
      [PlaceKit.needle]
    )
    XCTAssertEqual(
      save.others[0].items.map(\.item),
      ["coin"]
    )
  }

  /// What's in the way of the spot can be
  /// got past, and the person stays whole.
  func testLid() throws {
    var save = try twins(isAway: false)
    save.world.places[0].spots[0].layers = [
      Layer("Lid", 3),
    ]
    let open = try save.applying([
      .ally(
        "Urn", .layer(.lose(layer: "Lid"))
      ),
    ])
    XCTAssertEqual(
      open.world.here?.spots[0].layers, []
    )
    XCTAssertEqual(open.others, save.others)
  }

  /// Searching the person leaves the spot of
  /// that name alone, and both can be gone
  /// through in a turn.
  func testBothNamesakes() async throws {
    let first = try twins(isAway: false)
    let save = try await kit.play(
      [
        SearchKit().frisk("Urn", "a"),
        kit.search("Urn", "b"),
      ],
      on: first,
      PlaceTable(),
      [12, 11]
    )
    XCTAssertEqual(
      save.log[0].rolls.map(
        \.search?.things
      ),
      ["key", ""]
    )
    let person = save.others[0]
    XCTAssertEqual(
      person.items.map(\.item),
      ["coin", "key"]
    )
    XCTAssertEqual(
      save.world.here?.spots[0].secrets,
      [PlaceKit.ring]
    )
    // What only the person has is theirs.
    let after = try save.applying([
      .ally(
        "Urn", .use(item: "coin", count: 1)
      ),
      .ally(
        "Urn", .add(item: "cup", count: 1)
      ),
      .ally("Urn", .heal(1)),
    ])
    XCTAssertEqual(
      after.others[0].items.map(\.item),
      ["key", "cup"]
    )
  }
}
