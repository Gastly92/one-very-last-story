@testable import OneVeryLastStory
import XCTest

/// What's made of the Keeper's answers about
/// places, and what's gone on with when they
/// can't be used.
@MainActor
final class SiteTests: XCTestCase {
  private let kit = PlaceKit()
  private let door = Door(
    origin: "Crypt", sign: "A damp stair"
  )

  /// What can't be used, and what's gone on
  /// with then.
  func testPlain() throws {
    var save = try kit.save()
    let exits = PlaceKit.crypt.exits
    for (need, made) in [
      (.beyond(exits), []),
      (.here, []),
      (
        .beyond(exits),
        [
          Made(
            place: Place(name: "crypt"),
            sign: "A damp stair"
          ),
        ]
      ),
    ] as [(Site.Need, [Made])] {
      XCTAssertThrowsError(
        try Site(save: save, need: need)
          .settings(from: made)
      )
    }
    XCTAssertEqual(
      Site(
        save: save,
        need: .filling(PlaceKit.bare)
      )
      .plain
      .map(\.receipt),
      ["Crypt"]
    )
    for lead in [nil, "Moor"] {
      save.world = World(lead: lead)
      let plain = Site(
        save: save, need: .here
      )
        .plain
      let next = try save.applying(
        plain.map(Effect.place)
      )
      XCTAssertEqual(
        next.world.here?.name, lead ?? "Here"
      )
    }
    XCTAssertEqual(
      Site(save: save, need: .toward("Bay"))
        .plain.map(\.receipt),
      ["Bay"]
    )
  }

  /// Going nowhere that's made is refused,
  /// and notes with no place are dropped.
  func testNowhere() throws {
    let save = kit.fight.save
    XCTAssertThrowsError(
      try save.applying([
        .place(.went("Moor", minutes: 1)),
      ])
    )
    let noted = try save.applying([
      .place(.spotted(Nook(name: "Bin"))),
      .search(
        Found(who: "Bin", place: "moor")
      ),
    ])
    XCTAssertEqual(noted, save)
    let apart = try save.applying([
      .place(
        .laid(PlaceKit.cave, behind: door)
      ),
    ])
    XCTAssertEqual(
      apart.world.places, [PlaceKit.cave]
    )
    XCTAssertEqual(
      [
        Setting.lost("Moor"),
        .settled("Bay"),
        .spotted(Nook(name: "Bin")),
      ]
      .map(\.receipt),
      ["Moor", "Bay", "Bin"]
    )
  }

  /// The sample's Keeper answers whatever
  /// it's asked.
  func testSample() throws {
    let save = try kit.save()
    let needs: [Site.Need] = [
      .here,
      .filling(PlaceKit.bare),
      .beyond(PlaceKit.crypt.exits),
      .toward("Bay"),
    ]
    XCTAssertEqual(
      needs.map {
        Sample.places(
          Site(save: save, need: $0)
        )
        .map(\.place.name)
      },
      [
        ["The Watchtower"],
        ["Crypt"],
        ["The top room"],
        ["The top room"],
      ]
    )
  }
}
