@testable import OneVeryLastStory
import XCTest

/// After a death: a way back the Keeper
/// names and the judge allows, looked for as
/// a companion.
@MainActor
final class LivesTests: XCTestCase {
  private let kit = LivesKit()

  /// The character dies, with a way back:
  /// the story waits, and offers it.
  func testDeathWaits() async throws {
    let game = kit.fight.harm
      .campaign(kit.save)
    let table = LivesTable(
      [
        .changes(
          [],
          evidence: "",
          asides: Asides(way: kit.way)
        ),
      ],
      fates: [
        Fate(
          isDead: true,
          reason: "Brave.",
          way: kit.way
        ),
      ]
    )
    let save = try await kit.play(
      kit.death(), table, in: game
    )
    let trial = await table.trials.first
    XCTAssertEqual(trial?.way, kit.way)
    let asked = await table.requests.first
    XCTAssertEqual(asked?.isGrave, true)
    XCTAssertTrue(save.isOver)
    XCTAssertNil(save.footer)
    XCTAssertFalse(save.canSend("Go"))
    let roads = try XCTUnwrap(
      save.crossroads
    )
    XCTAssertEqual(roads.name, "Mara")
    XCTAssertEqual(roads.way, kit.way)
    XCTAssertEqual(
      roads.tries, [.seek("Bram")]
    )
    XCTAssertEqual(
      roads.follows,
      [.follow("Bram"), .follow("Guard")]
    )
    XCTAssertEqual(
      save.journal.last?.note,
      "They fell to the guard."
    )
    XCTAssertTrue(
      save.turnRows[0].notes.contains(
        "Judge allowed a way back: Brave."
      )
    )
  }

  /// Looking for it as Bram hands over their
  /// sheet, and the fallen lies there with
  /// their things.
  func testSeeks() async throws {
    let game = kit.fight.harm
      .campaign(kit.mourning(kit.way))
    let save = try await kit.choose(
      .seek("Bram"),
      [kit.tell("You kneel.")],
      LivesTable(),
      in: game
    )
    XCTAssertEqual(save.title, "Bram")
    XCTAssertEqual(
      save.log.last?.message,
      "As Bram, look for a way to bring "
        + "Mara back"
    )
    XCTAssertEqual(
      save.layers.map(\.name), ["Coat"]
    )
    XCTAssertEqual(
      save.items.map(\.item), ["moonflower"]
    )
    XCTAssertTrue(save.party.isEmpty)
    XCTAssertTrue(save.pools.isEmpty)
    XCTAssertTrue(save.needs.isEmpty)
    XCTAssertNil(save.limit)
    XCTAssertNil(save.journal[0].bond)
    let body = try XCTUnwrap(
      save.person("Mara")
    )
    XCTAssertTrue(body.isDown)
    XCTAssertEqual(
      body.items, kit.save.items
    )
    XCTAssertNil(body.traits[0].pool)
    XCTAssertEqual(save.search?.name, "Mara")
    XCTAssertEqual(
      save.search?.time, "10 hours"
    )
    // Nothing on the dead mends.
    XCTAssertThrowsError(
      try save.applying(
        [.ally("Mara", .heal(3))]
      )
    )
  }

  /// `kit.save` with Bram looking for the
  /// way back.
  private func seeking() throws -> Campaign {
    var save = kit.mourning(kit.way)
    _ = try save.take(.seek("Bram"))
    return kit.fight.harm.campaign(save)
  }

  /// Brought back in time: what it takes is
  /// used up, it leaves its mark, and the
  /// player has them again, with Bram
  /// beside them.
  func testReturns() async throws {
    let game = try seeking()
    let save = try await kit.play(
      [kit.revive(), kit.tell("Breath.")],
      LivesTable([kit.risen()]),
      in: game
    )
    XCTAssertEqual(save.title, "Mara")
    XCTAssertEqual(
      save.layers.map(\.now), [0, 3]
    )
    XCTAssertEqual(
      save.items, kit.save.items
    )
    XCTAssertEqual(
      save.pools, kit.save.pools
    )
    XCTAssertEqual(save.needs.count, 1)
    XCTAssertEqual(save.limit, 20)
    XCTAssertEqual(
      save.traits.map(\.name),
      ["Archery", "Cold hands"]
    )
    XCTAssertEqual(save.traits[0].bonus, 1)
    XCTAssertEqual(
      save.journal[0].bond, "friend"
    )
    XCTAssertEqual(
      save.party.map(\.name), ["Bram"]
    )
    XCTAssertEqual(
      save.party[0].items[0].count, 1
    )
    XCTAssertNil(save.person("Mara"))
    XCTAssertNil(save.search)
    XCTAssertEqual(
      save.story.last?.text, "mara is back"
    )
    // Only once.
    XCTAssertThrowsError(
      try save.applying(
        [.soul(.back("Mara"))]
      )
    )
  }

  /// Not without what it takes.
  func testNeedsItsThings() async throws {
    var save = kit.mourning(kit.way)
    save.party[0].items = []
    _ = try save.take(.seek("Bram"))
    let game = kit.fight.harm.campaign(save)
    let next = try await kit.play(
      [kit.revive(), kit.tell("Nothing.")],
      LivesTable(),
      in: game
    )
    XCTAssertEqual(next.title, "Bram")
    XCTAssertEqual(
      next.log.last?.mark?.notes?.count, 1
    )
  }

  /// The way back is only counted if the
  /// Keeper read it too.
  func testUnreadReturn() async throws {
    let game = try seeking()
    let table = LivesTable()
    let save = try await kit.play(
      [kit.revive(), kit.tell("Breath?")],
      table,
      in: game
    )
    let asked = await table.requests.count
    XCTAssertEqual(asked, 2)
    // The judge took the narrator's word.
    XCTAssertEqual(save.title, "Mara")
  }

  /// Too late, by the Keeper's minutes: no
  /// telling brings them back.
  func testTooLate() async throws {
    let game = try seeking()
    let late = kit.risen(601)
    let save = try await kit.play(
      [kit.revive(), kit.tell("Breath.")],
      LivesTable([late, late]),
      in: game
    )
    XCTAssertEqual(save.title, "Bram")
    XCTAssertEqual(
      save.items[0].count, 3
    )
    XCTAssertNil(save.quest)
    XCTAssertEqual(
      save.story.last?.text,
      "Time ran out for Mara"
    )
    XCTAssertFalse(save.isOver)
  }

  /// Time running out on its own closes it
  /// too.
  func testLapses() async throws {
    let game = try seeking()
    let save = try await kit.play(
      [kit.tell("You sleep.")],
      LivesTable([
        .changes(
          [], evidence: "", minutes: 601
        ),
      ]),
      in: game
    )
    XCTAssertNil(save.search)
    XCTAssertTrue(save.isFallen("MARA"))
    XCTAssertEqual(
      save.suggestions, ["Rest"]
    )
  }
}
