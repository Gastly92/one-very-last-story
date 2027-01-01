@testable import OneVeryLastStory
import XCTest

/// After a death: walking the way back,
/// going on as someone else, or the end.
@MainActor
final class HandoverTests: XCTestCase {
  private let kit = LivesKit()

  private func campaign(
    _ save: Save
  ) -> Campaign {
    kit.fight.harm.campaign(save)
  }

  /// The fallen walk it themselves, needing
  /// nothing, and come back weaker.
  func testWalks() async throws {
    let game = campaign(
      kit.mourning(kit.path)
    )
    XCTAssertEqual(
      game.save?.crossroads?.tries, [.walk]
    )
    var save = try await kit.choose(
      .walk,
      [kit.tell("Grey sand.")],
      LivesTable(),
      in: game
    )
    XCTAssertEqual(save.title, "Mara")
    XCTAssertEqual(
      save.log.last?.message,
      "Walk the way back"
    )
    XCTAssertEqual(
      save.layers.map(\.now), [0, 3]
    )
    XCTAssertTrue(save.needs.isEmpty)
    XCTAssertEqual(
      save.items, kit.save.items
    )
    save = try await kit.play(
      [kit.revive(), kit.tell("Breath.")],
      LivesTable([kit.risen()]),
      in: game
    )
    XCTAssertEqual(save.needs.count, 1)
    XCTAssertEqual(
      save.layers.map(\.full), [4, 5]
    )
    XCTAssertEqual(
      save.traits.last?.name, "Cold hands"
    )
    XCTAssertEqual(save.party.count, 1)
    XCTAssertNil(save.quest)
    XCTAssertFalse(save.isFallen("Mara"))
  }

  /// `kit`'s character walking back, with
  /// `party` left behind.
  private func walking(
    _ party: [Companion] = []
  ) throws -> Campaign {
    var save = kit.mourning(kit.path)
    save.party = party
    save.others = []
    _ = try save.take(.walk)
    return campaign(save)
  }

  private var sleep: Review {
    .changes([], evidence: "", minutes: 601)
  }

  /// Out of time on the way, the death
  /// stands: with no one to go on as, the
  /// story is over.
  func testWalksTooLong() async throws {
    var save = try await kit.play(
      [kit.tell("Sand.")],
      LivesTable([sleep]),
      in: try walking()
    )
    XCTAssertTrue(save.isOver)
    XCTAssertNotNil(save.footer)
    XCTAssertNil(save.crossroads)
    XCTAssertEqual(save.health, 0)
    save = try await kit.play(
      [kit.tell("Sand.")],
      LivesTable([sleep]),
      in: try walking([kit.fight.bram])
    )
    XCTAssertNil(save.footer)
    XCTAssertEqual(
      save.crossroads?.follows,
      [.follow("Bram")]
    )
    XCTAssertNil(save.crossroads?.way)
  }

  /// A second death on the way is the last,
  /// even in the turn that brought them
  /// back.
  func testDiesOnTheWay() async throws {
    for first in [[], [kit.revive()]] {
      let read = first.isEmpty
        ? [] : [kit.risen()]
      let save = try await kit.play(
        first + kit.death("Someone"),
        LivesTable(
          read,
          fates: [
            Fate(
              isDead: true,
              reason: "",
              way: kit.path
            ),
          ]
        ),
        in: try walking([kit.fight.bram])
      )
      XCTAssertEqual(
        save.lives.fallen.map(\.name),
        ["Mara"]
      )
      XCTAssertNotNil(save.crossroads)
      XCTAssertNil(save.crossroads?.way)
    }
  }

  /// Going on as the foe: whoever was with
  /// the fallen isn't with them, and the
  /// death stands.
  func testFollowsTheFoe() async throws {
    let game = campaign(
      kit.mourning(kit.way)
    )
    let save = try await kit.choose(
      .follow("Guard"),
      [kit.tell("You wipe the blade.")],
      LivesTable(),
      in: game
    )
    XCTAssertEqual(save.title, "Guard")
    XCTAssertEqual(
      save.log.last?.message,
      "Go on as Guard"
    )
    XCTAssertTrue(save.party.isEmpty)
    XCTAssertEqual(
      save.others.map(\.name),
      ["Bram", "Mara"]
    )
    XCTAssertNil(save.quest)
    XCTAssertTrue(save.isFallen("Mara"))
    XCTAssertEqual(
      save.lives.fallen[0].bonds,
      ["bram": "friend"]
    )
  }

  /// No one looks for a way back for a foe.
  func testFoeDropsTheSearch() throws {
    var save = kit.mourning(kit.way)
    _ = try save.take(.seek("Bram"))
    save.lives.fallen.append(
      Fallen(name: "Bram", how: "")
    )
    save.games.table = GameKit.riddle
    _ = try save.take(.follow("Guard"))
    XCTAssertNil(save.games.table)
    XCTAssertNil(save.quest)
  }

  /// Someone with no sheet yet gets one
  /// from the Keeper first.
  func testMakesTheirSheet() async throws {
    var start = kit.mourning(nil)
    start.party[0].layers = []
    let game = campaign(start)
    let save = try await kit.choose(
      .follow("Bram"),
      [kit.tell("You run.")],
      LivesTable(sheet: kit.fight.bram),
      in: game
    )
    XCTAssertEqual(
      save.layers, kit.fight.bram.layers
    )
  }

  /// The end is the player's to choose, and
  /// asks no one.
  func testEnds() async throws {
    var start = kit.mourning(kit.way)
    var old = Fallen(name: "Ilse", how: "")
    old.stage = .sought
    start.lives.fallen.append(old)
    let save = try await kit.choose(
      .end,
      [],
      LivesTable(),
      in: campaign(start)
    )
    XCTAssertTrue(save.isOver)
    XCTAssertNil(save.pending)
    XCTAssertNil(save.crossroads)
    XCTAssertNil(save.quest)
    XCTAssertNotNil(save.footer)
  }

  /// A path that isn't open, or a choice
  /// while a turn is unfinished, changes
  /// nothing.
  func testRefusesOtherPaths() async {
    var busy = kit.mourning(nil)
    busy.pending = Pending(
      id: "a", start: 0, message: "Go"
    )
    let tries: [(Save, TurnError)] = [
      (kit.mourning(nil), .stale),
      (kit.save, .stale),
      (busy, .busy),
    ]
    for (start, error) in tries {
      let game = campaign(start)
      do {
        _ = try await kit.choose(
          .seek("Bram"),
          [],
          LivesTable(),
          in: game
        )
        XCTFail("Chosen")
      } catch let found as TurnError {
        XCTAssertEqual(found, error)
      } catch {
        XCTFail("\(error)")
      }
      XCTAssertEqual(game.save, start)
    }
  }
}
