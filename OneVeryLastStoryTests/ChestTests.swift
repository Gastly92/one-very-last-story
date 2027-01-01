@testable import OneVeryLastStory
import XCTest

/// Spots of one name in two places.
@MainActor
final class ChestTests: XCTestCase {
  private let kit = PlaceKit()

  /// The crypt's chest with a ring, and the
  /// cave's behind the stair with a pearl.
  private func chests() throws -> Save {
    var crypt = PlaceKit.crypt
    crypt.spots = [
      PlaceKit.spot(
        "Chest", [PlaceKit.ring]
      ),
    ]
    var cave = PlaceKit.cave
    cave.isFilled = true
    cave.spots = [
      PlaceKit.spot(
        "Chest",
        [
          Secret(
            stack: Stack(
              item: "pearl", count: 1
            ),
            target: 5
          ),
        ]
      ),
    ]
    let save = try kit.save(in: crypt)
    return try save.applying([
      .place(
        .laid(
          cave,
          behind: Door(
            origin: "Crypt",
            sign: "A damp stair"
          )
        )
      ),
    ])
  }

  /// Two places' chests are two: both can be
  /// gone through in a turn, and what's in
  /// one isn't had from the other.
  func testTwoChests() async throws {
    let save = try await kit.play(
      [
        kit.search("Chest", "a"),
        kit.go("A damp stair"),
        .stage(
          action: "b",
          effects: [
            .ally(
              "Chest",
              .add(item: "ring", count: 1)
            ),
          ]
        ),
        kit.search("Chest", "c"),
      ],
      on: try chests(),
      PlaceTable(),
      [12, 6]
    )
    XCTAssertEqual(
      save.log[0].rolls.map(
        \.search?.things
      ),
      ["ring", "pearl"]
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertEqual(
      save.world.places.map {
        $0.spots[0].items.map(\.item)
      },
      [["ring"], ["pearl"]]
    )
  }

  /// Taken from the first, it can be put in
  /// the second.
  func testMovedOver() async throws {
    let save = try await kit.play(
      [
        kit.search("Chest", "a"),
        .stage(
          action: "b",
          effects: kit.taking(
            "ring", "Chest"
          )
        ),
        kit.go("A damp stair"),
        .stage(
          action: "c",
          effects: [
            .use(item: "ring", count: 1),
            .ally(
              "Chest",
              .add(item: "ring", count: 1)
            ),
          ]
        ),
      ],
      on: try chests(),
      PlaceTable(reads: [
        .changes(
          [
            .add(item: "ring", count: 1),
            .use(item: "ring", count: 1),
          ],
          evidence: ""
        ),
      ]),
      [12]
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 0
    )
    XCTAssertEqual(
      save.world.places.map {
        $0.spots[0].items.map(\.item)
      },
      [[], ["ring"]]
    )
  }
}
