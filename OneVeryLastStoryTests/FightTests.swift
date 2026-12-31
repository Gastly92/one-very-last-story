@testable import OneVeryLastStory
import XCTest

/// Turns that end on blows for others: whom
/// they hit, who answers for them, and what
/// the dice do.
@MainActor
final class FightTests: XCTestCase {
  private let fight = FightKit()

  /// One exchange hurts everyone: the
  /// Guardian answers for the character and
  /// Bram, the Keeper for the guard, and
  /// each has their own line and layers.
  func testExchange() async throws {
    let table = FightTable(
      wards: [
        fight.met("guard", "Helm", .die(6)),
      ],
      guards: [
        Guarding(
          defense: Defense(
            layer: "Mail", answer: .die(4)
          ),
          others: fight.met(
            "Bram", "Coat", .through
          )
        ),
      ]
    )
    let save = try await fight.fought(
      [
        fight.blow("BRAM"), fight.blow(nil),
        fight.blow("Guard"),
        fight.blow("guard", 20),
      ],
      table,
      [5, 2, 1, 7, 2]
    )
    XCTAssertEqual(
      save.log.last?.hits?.map(\.summary),
      [
        "A cut: harm 5 − 2 (Mail) = 3",
        "Bram · A cut: harm 1",
        "Guard · A cut: harm 7 − 2 (Helm)"
          + " = 5",
      ]
    )
    XCTAssertEqual(
      save.log.last?.effects.map(\.receipt),
      [
        "Mail −3", "Coat −1 (Bram)",
        "Helm −3 (Guard)",
        "Orders −2 (Guard)",
      ]
    )
    let peril = await table.perils.first
    let asked = await table.requests.first
    XCTAssertEqual(
      [
        peril?.others.map(\.who),
        asked?.foes.map(\.who),
      ],
      [["Bram"], ["Guard"]]
    )
  }

  /// A good play helps the character's side
  /// and hurts a foe more; the turn's first
  /// roll's holds.
  func testPlay() async throws {
    let table = FightTable(
      wards: [
        fight.met("Guard", "Helm", .die(4)),
      ],
      guards: [
        fight.shield(
          "Bram", "Coat", .die(4)
        ),
      ]
    )
    let save = try await fight.fought(
      [
        fight.blow("Bram", play: 2),
        fight.blow("Guard", play: 2),
      ],
      table,
      [4, 1, 4, 1]
    )
    XCTAssertEqual(
      save.log.last?.hits?.map(\.harm),
      [1, 5]
    )
    XCTAssertEqual(
      save.log.last?.hits?.last?.summary,
      "Guard · A cut: harm 4 − 1 (Helm) "
        + "+ 2 (your play) = 5"
    )
  }

  /// If something was rolled, its view of
  /// the play counts instead.
  func testRolledPlay() {
    var rolled = Pending(
      id: "t", start: 0, message: "Go"
    )
    rolled.rolls = [
      Roll(
        action: "a",
        label: "a",
        target: 1,
        result: 1,
        play: -3
      ),
    ]
    let aimed = rolled.aiming(
      [
        fight.blow("Bram", play: 2),
        fight.blow("Guard", play: 2),
      ],
      on: fight.save
    )
    XCTAssertEqual(
      aimed.strikes.map(\.play), [-3, 3]
    )
  }

  /// A foe can be immune, and one out of the
  /// fight isn't hit again. Nothing else
  /// asks the Guardian.
  func testImmuneAndDown() async throws {
    var start = fight.save
    var fallen = fight.guardsman
    fallen = FightKit.sheet(
      "Fallen", [Layer("Grit", 2)]
    )
    fallen.layers[0].now = 0
    start.others.append(fallen)
    let table = FightTable(
      wards: [
        fight.met("Guard", "Helm", .immune),
      ]
    )
    let save = try await fight.fought(
      [
        fight.blow("Guard"),
        fight.blow("Fallen"),
      ],
      table,
      [],
      on: start
    )
    XCTAssertEqual(
      save.log.last?.hits?.map(\.summary),
      ["Guard · A cut: Helm stops it"]
    )
    let perils = await table.perils
    XCTAssertTrue(perils.isEmpty)
  }

  /// A Keeper's answer that leaves someone
  /// out, or names a layer they lack, is
  /// asked for again; then they're met
  /// plainly.
  func testUnreadDefense() async throws {
    let table = FightTable(
      wards: [
        [],
        fight.met("Guard", "Cape", .immune),
      ]
    )
    let save = try await fight.fought(
      [fight.blow("Guard")], table, [6, 2]
    )
    XCTAssertEqual(
      save.here[0].layers.map(\.now), [0, 4]
    )
    XCTAssertEqual(
      save.log.last?.mark?.notes,
      [
        "the review: no defense for Guard",
        "the review: Guard: there's no "
          + "layer Cape",
      ]
    )
  }

  /// With no usable answer from the Guardian
  /// the character's side isn't hurt, but
  /// their foes still are.
  func testGuardianUnread() async throws {
    let table = FightTable(
      wards: [
        fight.met("Guard", "Helm", .die(4)),
      ],
      guards: [Guarding(), Guarding()]
    )
    let save = try await fight.fought(
      [
        fight.blow("Bram"),
        fight.blow("Guard"),
      ],
      table,
      [3, 1]
    )
    XCTAssertEqual(save.party, [fight.bram])
    XCTAssertEqual(
      save.here[0].layers[0].now, 1
    )
    XCTAssertEqual(
      save.log.last?.mark?.lapse, .guardian
    )
  }

  /// A blow no die fits ends a companion's
  /// fight, not the story: no judge.
  func testCompanionFalls() async throws {
    let table = FightTable(
      guards: [
        fight.shield(
          "Bram", "Coat", .die(4)
        ),
      ]
    )
    let save = try await fight.fought(
      [fight.blow("Bram", nil)], table, []
    )
    XCTAssertTrue(save.party[0].isDown)
    XCTAssertFalse(save.isOver)
    let claims = await table.claims
    XCTAssertTrue(claims.isEmpty)
  }

  /// A turn that ends on a blow for anyone
  /// can't be thrown away.
  func testCanDrop() {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    XCTAssertTrue(pending.canDrop)
    pending.draft = fight.harm.ending()
    XCTAssertTrue(pending.canDrop)
    pending.draft?.strikes = [
      fight.blow("Guard"),
    ]
    XCTAssertFalse(pending.canDrop)
  }

  /// A person who's gone by the time the
  /// dice are rolled isn't hit.
  func testGone() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "a",
        effects: [.leave("Bram")]
      ),
    ]
    var ending = fight.harm.ending()
    ending.strikes = [fight.blow("Nobody")]
    let weighed = try pending.weighing(
      ending,
      on: fight.save,
      as: .agreed
    ) { $0 }
    XCTAssertNil(weighed.turn.toll)
    var save = fight.save
    XCTAssertEqual(
      save.strike("Nobody", 2, over: [0]), []
    )
  }
}
