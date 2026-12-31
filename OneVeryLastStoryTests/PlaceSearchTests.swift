@testable import OneVeryLastStory
import XCTest

/// Searching a place: the app looks at the
/// spot's sheet, and says only what turned
/// up.
@MainActor
final class PlaceSearchTests: XCTestCase {
  private let kit = PlaceKit()

  private func line(
    _ save: Save,
    _ slot: Int = 0
  ) -> String {
    save.log[0].rolls[slot].summary
  }

  private func reader() -> PlaceTable {
    PlaceTable(
      [[Made(place: PlaceKit.crypt)]],
      reads: [
        .changes(
          [.add(item: "ring", count: 1)],
          evidence: ""
        ),
      ]
    )
  }

  /// A place that's only laid out is filled
  /// in before it's searched, and the Keeper
  /// isn't told what the player tries. What
  /// was found is taken once.
  func testFindsAndTakes() async throws {
    let table = reader()
    let start = try kit.save(
      in: PlaceKit.bare
    )
    let bare = try XCTUnwrap(
      start.world.here
    )
    let save = try await kit.play(
      [
        kit.search("Shelf"),
        .stage(
          action: "take",
          effects: kit.taking(
            "ring", "shelf"
          )
        ),
      ],
      on: start,
      table,
      [12]
    )
    XCTAssertEqual(
      line(save),
      "Look: rolled 12: found ring"
    )
    XCTAssertTrue(
      save.log[0].rolls[0].worked
    )
    XCTAssertEqual(save.count(of: "ring"), 1)
    let place = try XCTUnwrap(
      save.world.here
    )
    XCTAssertTrue(place.isFilled)
    var shelf = PlaceKit.spot("Shelf")
    shelf.searched = 1
    XCTAssertEqual(place.spots[2], shelf)
    XCTAssertThrowsError(
      try save.applying(
        kit.taking("ring", "Shelf")
      )
    )
    let sites = await table.sites
    XCTAssertEqual(
      sites.map(\.need),
      [.filling(bare)]
    )
    XCTAssertFalse(
      ChatGPT.wanted(sites[0])
        .contains("Go on")
    )
  }

  /// A poor roll, a spot with nothing and
  /// one nobody made all read the same.
  func testNothing() async throws {
    var start = try kit.save()
    let slot = 2
    start.world.places[0].spots[slot]
      .secrets = []
    var lines: [String] = []
    for (save, spot) in [
      (try kit.save(), "Shelf"),
      (start, "Shelf"),
      (start, "Cobweb"),
    ] {
      let after = try await kit.play(
        [kit.search(spot)],
        on: save,
        PlaceTable(),
        [11]
      )
      lines.append(line(after))
      XCTAssertFalse(
        ChatGPT.sheet(after).contains("ring")
      )
    }
    XCTAssertEqual(
      Set(lines),
      ["Look: rolled 11: nothing found"]
    )
  }

  /// What nobody made is there from then on,
  /// and stays empty when the rest comes in.
  func testNewSpot() async throws {
    let save = try await kit.play(
      [kit.search("Cobweb")],
      on: try kit.save(),
      PlaceTable(),
      [20]
    )
    let spots = try XCTUnwrap(
      save.world.here?.spots
    )
    XCTAssertEqual(
      spots.last?.name, "Cobweb"
    )
    XCTAssertEqual(spots.last?.searched, 1)
  }

  /// What's in the way comes first, and
  /// anyone sees it. Once it's off, the spot
  /// can be searched in the same turn. The
  /// last layer of a spot can go too.
  func testInTheWay() async throws {
    let save = try await kit.play(
      [
        kit.search("Coffin", "a"),
        .stage(
          action: "open",
          effects: [
            .ally(
              "Coffin",
              .layer(.lose(layer: "Lid"))
            ),
          ]
        ),
        kit.search("Coffin", "b"),
      ],
      on: try kit.save(),
      PlaceTable(),
      [20]
    )
    XCTAssertEqual(
      line(save),
      "Look: rolled 20: found ring"
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertEqual(
      save.world.here?.spots[0].layers, []
    )
  }

  /// The place the Keeper made stays as it
  /// is when the call that needed it is
  /// refused, and the note is kept.
  func testRefusedKeepsPlace() async throws {
    let table = PlaceTable(
      [[Made(place: PlaceKit.crypt)]]
    )
    let save = try await kit.play(
      [
        kit.search("Coffin", "a"),
        .stage(
          action: "take",
          effects: kit.taking(
            "bell", "Shelf"
          )
        ),
        kit.search("Shelf", "b"),
      ],
      on: try kit.save(in: PlaceKit.bare),
      table,
      [3]
    )
    let asked = await table.sites.count
    XCTAssertEqual(asked, 1)
    XCTAssertEqual(
      save.log[0].mark?.refused, 2
    )
  }

  /// A careful look round shows signs, not
  /// what they're signs of, and only once.
  func testLookRound() async throws {
    let save = try await kit.play(
      [
        kit.search(Frisk.around, "a"),
        kit.search("crypt", "b", by: "Bram"),
      ],
      on: try kit.save(),
      PlaceTable(),
      [7, 10]
    )
    XCTAssertEqual(
      line(save),
      "Look: rolled 7: found a clean patch "
        + "in the dust, a clean patch in "
        + "the dust"
    )
    XCTAssertEqual(
      line(save, 1),
      "Bram · Look: rolled 10: found a "
        + "bead of wax"
    )
    let sheet = ChatGPT.sheet(save)
    XCTAssertTrue(
      sheet.contains("Altar (a bead of wax)")
    )
    XCTAssertFalse(sheet.contains("needle"))
    let blind = try await kit.play(
      [
        kit.search(Frisk.around, "a"),
        kit.search(Frisk.around, "b"),
      ],
      on: try kit.save(),
      PlaceTable(),
      [1]
    )
    XCTAssertEqual(
      line(blind),
      "Look: rolled 1: nothing found"
    )
    XCTAssertEqual(
      blind.log[0].mark?.refused, 1
    )
  }
}
