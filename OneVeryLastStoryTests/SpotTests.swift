@testable import OneVeryLastStory
import XCTest

/// Spots the narrator fills in.
@MainActor
final class SpotTests: XCTestCase {
  private let kit = PlaceKit()

  /// No room for another spot is refused,
  /// and no name at all is too.
  func testFull() async throws {
    var place = PlaceKit.crypt
    place.spots = (0..<Place.most * 2).map {
      PlaceKit.spot("Niche \($0)")
    }
    let save = try await kit.play(
      [kit.search("Cobweb")],
      on: try kit.save(in: place)
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertNil(Nook(name: " ").sheet)
  }

  /// A spot named as a person would be is
  /// still a spot, and searched once a turn.
  func testNamedAsOne() async throws {
    let save = try await kit.play(
      [
        SearchKit().frisk("Shelf", "a"),
        kit.search("Shelf", "b"),
      ],
      on: try kit.save(),
      PlaceTable(),
      [12]
    )
    XCTAssertEqual(
      save.log[0].rolls.map(
        \.search?.things
      ),
      ["ring"]
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
  }

  /// What the narrator filled in is true
  /// from then on, whatever becomes of its
  /// other changes.
  func testSpot() async throws {
    let save = try await kit.play(
      [
        .stage(
          action: "note",
          effects: [
            .place(
              .spotted(
                Nook(
                  name: "Bin", note: "empty"
                )
              )
            ),
            .place(
              .spotted(
                Nook(
                  name: "shelf",
                  note: "broken"
                )
              )
            ),
            .place(
              .spotted(Nook(name: "Bin"))
            ),
          ]
        ),
      ],
      on: try kit.save()
    )
    let spots = save.world.here?.spots ?? []
    XCTAssertEqual(
      spots.map(\.note),
      ["", "", "broken", "empty"]
    )
    XCTAssertTrue(
      save.log[0].effects
        .allSatisfy(\.isNote)
    )
  }
}
