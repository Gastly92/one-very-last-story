@testable import OneVeryLastStory
import XCTest

/// A correction keeps what pays for a roll,
/// readings agree by the ledger's rules,
/// and the narrator corrects a turn once.
@MainActor
final class ReconcileTests: XCTestCase {
  private let kit = TurnKit()
  private let arrow = Effect.add(
    item: "arrow", count: 1
  )

  /// An arrow picked up, then shot: the
  /// correction stays before the shot's
  /// cost, so the turn still adds up, and
  /// nothing is rolled again.
  func testCorrectionKeepsWhatPaysForRoll()
    async throws {
    let game = kit.campaign()
    var empty = try XCTUnwrap(game.save)
    empty.items.removeAll {
      $0.item == "arrow"
    }
    game.keep(empty)
    let narrator = ScriptNarrator([
      .stage(
        action: "loot", effects: [arrow]
      ),
      kit.shot,
      .finish(kit.done),
    ])
    let both = [arrow, ShootNarrator.arrow]
    let reviewer = ScriptReviewer([
      .changes([.gainGold(1)], evidence: ""),
      .changes(both, evidence: "b"),
    ])
    let die = FakeDie([9])
    let runner = kit.runner(
      narrator, die, reviewer: reviewer
    )
    try await runner.play(
      "Grab and shoot", in: game
    )
    XCTAssertEqual(
      game.save?.log.last?.effects, both
    )
    XCTAssertNil(kit.arrows(game))
    XCTAssertEqual(die.rolls, 1)
    let reviewed = await narrator.reviewed
    XCTAssertEqual(
      reviewed, [[.gainGold(1)]]
    )
  }

  /// After a correction, an answer to the
  /// reviewer's question doesn't buy the
  /// narrator a second one.
  func testOneCorrectionPerTurn()
    async throws {
    let game = kit.campaign()
    let torch = Effect.add(
      item: "torch", count: 1
    )
    let narrator = ScriptNarrator([
      .finish(kit.done),
    ])
    let reviewer = ScriptReviewer([
      .changes([torch], evidence: "torch"),
      .unclear("Which hand?"),
      .changes([torch], evidence: "torch"),
    ])
    let runner = kit.runner(
      narrator, reviewer: reviewer
    )
    try await runner.submit("Look", in: game)
    XCTAssertEqual(
      game.save?.pending?.corrected, true
    )
    do {
      try await runner.submit(
        "The left", in: game
      )
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .disputed
      )
    }
    let reviewed = await narrator.reviewed
    XCTAssertEqual(reviewed.count, 1)
    XCTAssertNotNil(game.save?.pending)
  }

  /// At full health a heal and a hurt of
  /// two lose two: a reading of no change
  /// doesn't agree, so nothing is saved.
  func testCappedHealIsAChange() async {
    let game = kit.campaign()
    let narrator = ScriptNarrator([
      .stage(
        action: "rest",
        effects: [.heal(2), .hurt(2)]
      ),
      .finish(kit.done),
    ])
    await kit.refuse(
      "Rest",
      in: game,
      with: narrator,
      as: TurnError.disputed,
      reviewer: ScriptReviewer([
        .changes([], evidence: ""),
        .changes([], evidence: ""),
      ])
    )
    XCTAssertEqual(game.save?.health, 10)
    XCTAssertEqual(game.save?.log, [])
  }

  func testHoldingsFollowTheLedger() {
    let save = Save.start()
    let rope = Effect.add(
      item: "rope", count: 1
    )
    XCTAssertTrue(
      Holdings.agree(
        [.spendGold(2)],
        [.spendGold(1), .spendGold(1)],
        on: save
      )
    )
    XCTAssertTrue(
      Holdings.agree(
        [rope, arrow],
        [arrow, rope],
        on: save
      )
    )
    XCTAssertFalse(
      Holdings.agree(
        [.add(item: "Rope", count: 1)],
        [rope],
        on: save
      )
    )
    XCTAssertFalse(
      Holdings.agree(
        [], [.heal(2), .hurt(2)], on: save
      )
    )
    XCTAssertFalse(
      Holdings.agree(
        [.spendGold(9)],
        [.spendGold(9)],
        on: save
      )
    )
  }
}
