@testable import OneVeryLastStory
import XCTest

/// Traps: hidden things that hurt whoever
/// misses them.
@MainActor
final class TrapTests: XCTestCase {
  private let kit = PlaceKit()

  /// Whoever searches and misses it is hit
  /// when the turn ends, once, whatever blow
  /// the narrator gives for them.
  func testSetOff() async throws {
    for who in [nil, "Bram"] {
      let table = PlaceTable()
      let game = kit.fight.harm.campaign(
        try kit.save()
      )
      var runner = kit.fight.runner(
        [
          kit.search("Altar", by: who),
          kit.fight.finish([
            kit.fight.blow(who, 20),
          ]),
        ],
        table,
        FakeDie([14])
      )
      runner.cast = FakeDie([1, 1]).cast
      try await runner.play("Go", in: game)
      let entry = try XCTUnwrap(
        game.save?.log[0]
      )
      let title = who.map { "\($0) · Look" }
        ?? "Look"
      XCTAssertEqual(
        entry.rolls[0].summary,
        "\(title): rolled 14: set off needle"
      )
      XCTAssertFalse(entry.rolls[0].worked)
      XCTAssertEqual(
        game.save?.rolls[0].card.detail,
        "Rolled 14: set off needle"
      )
      XCTAssertEqual(
        entry.hits?.map(\.what), ["needle"]
      )
      XCTAssertEqual(
        entry.hits?.map(\.who), [who]
      )
      let altar = game.save?.world.here?
        .spots[1]
      XCTAssertEqual(altar?.secrets, [])
      XCTAssertEqual(altar?.note, "")
    }
  }

  /// Taking something off the spot sets it
  /// off too, and the narrator is told.
  func testTaking() async throws {
    let table = PlaceTable(reads: [
      .changes(
        [.add(item: "candle", count: 1)],
        evidence: ""
      ),
    ])
    let save = try await kit.play(
      [
        .stage(
          action: "take",
          effects: kit.taking(
            "candle", "Altar"
          )
        ),
      ],
      on: try kit.save(),
      table,
      harm: [2, 1]
    )
    XCTAssertEqual(
      save.log[0].hits?.map(\.what),
      ["needle"]
    )
    XCTAssertEqual(
      ChatGPT.trapped([
        Blow(what: "needle"),
        kit.fight.blow("Bram"),
      ]),
      "Set off: needle, on the character; "
        + "a cut, on Bram"
    )
  }

  /// A good search shows it, and then it
  /// goes off for no one. It isn't a thing
  /// to take.
  func testNoticed() async throws {
    let table = PlaceTable(reads: [
      .changes(
        [.add(item: "candle", count: 1)],
        evidence: ""
      ),
    ])
    let save = try await kit.play(
      [
        kit.search("Altar"),
        .stage(
          action: "take",
          effects: kit.taking(
            "candle", "Altar"
          )
        ),
      ],
      on: try kit.save(),
      table,
      [15]
    )
    XCTAssertEqual(
      save.log[0].rolls[0].summary,
      "Look: rolled 15. Needle."
    )
    XCTAssertNil(save.log[0].hits)
    let altar = save.world.here?.spots[1]
    XCTAssertEqual(altar?.note, "needle")
    XCTAssertEqual(
      altar?.items.map(\.count), [1]
    )
  }

  /// The crypt with a second altar like the
  /// first.
  private func altars() throws -> Save {
    var place = PlaceKit.crypt
    var niche = PlaceKit.spot(
      "Niche", [PlaceKit.needle]
    )
    niche.items = place.spots[1].items
    place.spots.append(niche)
    return try kit.save(in: place)
  }

  /// Every trap that goes off does its harm:
  /// a change touches one spot, and once
  /// caught, the character goes through no
  /// other this turn. That one stays set.
  func testOneEach() async throws {
    let both = kit.taking("candle", "Altar")
      + kit.taking("candle", "Niche")
    let save = try await kit.play(
      [
        .stage(
          action: "both", effects: both
        ),
        .stage(
          action: "one",
          effects: kit.taking(
            "candle", "Altar"
          )
        ),
        .stage(
          action: "two",
          effects: kit.taking(
            "candle", "Niche"
          )
        ),
        kit.search("Niche", by: "Bram"),
      ],
      on: try altars(),
      PlaceTable(reads: [
        .changes(
          [.add(item: "candle", count: 1)],
          evidence: ""
        ),
      ]),
      [2],
      harm: [1, 1, 1, 1]
    )
    let entry = save.log[0]
    XCTAssertEqual(entry.mark?.refused, 2)
    XCTAssertEqual(
      entry.hits?.map(\.who), [nil, "Bram"]
    )
    XCTAssertEqual(
      save.count(of: "candle"), 1
    )
    XCTAssertEqual(
      save.world.here?.spots[3].items
        .map(\.count),
      [2]
    )
  }

  /// So it is when the turn is picked up
  /// again from what was saved.
  func testCaughtIsKept() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.spring(
      PlaceKit.needle,
      on: "Altar",
      in: "crypt",
      by: nil
    )
    let read = try JSONDecoder().decode(
      Pending.self,
      from: try JSONEncoder().encode(pending)
    )
    XCTAssertThrowsError(
      try read.spared(nil)
    )
    XCTAssertNoThrow(
      try read.spared("Bram")
    )
    let niche = PlaceKit.spot("Niche")
    XCTAssertThrowsError(
      try read.allow(
        niche, by: nil, in: "crypt"
      )
    )
  }

  /// A turn that set one off can't be
  /// dropped, and is kept so.
  func testKept() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    XCTAssertTrue(pending.canDrop)
    pending.spring(
      PlaceKit.needle,
      on: "Altar",
      in: "crypt",
      by: nil
    )
    pending.strayed = "Moor"
    XCTAssertFalse(pending.canDrop)
    let read = try JSONDecoder().decode(
      Pending.self,
      from: try JSONEncoder().encode(pending)
    )
    XCTAssertEqual(read, pending)
    pending.toll = Toll(outcome: .agreed)
    XCTAssertNil(
      pending.landing(
        Ending(
          text: [], suggestions: [], scene: 0
        )
      ).own
    )
  }
}
