@testable import OneVeryLastStory
import XCTest

/// A correction keeps what pays for a roll
/// and the order around roll costs,
/// readings agree by the ledger's rules,
/// and the narrator corrects a turn once.
@MainActor
final class ReconcileTests: XCTestCase {
  private let kit = TurnKit()
  private let arrow = Effect.add(
    item: "arrow", count: 1
  )

  /// Gold, then a climb costing 2 HP, then
  /// a 2 HP rest.
  private let climb: [Step] = [
    .stage(
      action: "loot", effects: [.gainGold(1)]
    ),
    .roll(
      Request(
        action: "climb",
        label: "Climb",
        target: 5,
        cost: [.hurt(2)]
      )
    ),
    .stage(
      action: "rest", effects: [.heal(2)]
    ),
    .finish(
      Ending(
        text: ["Done."],
        suggestions: [],
        scene: 0
      )
    ),
  ]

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

  /// Gold picked up, a climb that costs 2
  /// HP, then a 2 HP rest: a correction of
  /// the story alone keeps every stage
  /// where it was, so the turn still ends
  /// at full health.
  func testStoryCorrectionKeepsStages()
    async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(climb)
    let reviewer = ScriptReviewer([
      .changes([.gainGold(5)], evidence: ""),
      .changes([.gainGold(1)], evidence: ""),
    ])
    let die = FakeDie([9])
    let runner = kit.runner(
      narrator, die, reviewer: reviewer
    )
    try await runner.play("Climb", in: game)
    XCTAssertEqual(
      game.save?.log.last?.effects,
      [.gainGold(1), .hurt(2), .heal(2)]
    )
    XCTAssertEqual(game.save?.health, 10)
    XCTAssertEqual(game.save?.gold, 6)
    XCTAssertEqual(die.rolls, 1)
  }

  /// The same turn, corrected to drop the
  /// rest: whether new changes go before or
  /// after the climb's cost is unclear, so
  /// the correction is refused. Its one try
  /// is spent and saved as drafted, and the
  /// judge settles the turn; with the judge
  /// unreachable, finishing it after
  /// reopening reviews it again and keeps
  /// the narrator's changes.
  func testUnclearCorrectionGoesToJudge()
    async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      climb,
      fixes: [
        Correction(
          effects: [.gainGold(1)],
          text: ["Done."]
        ),
      ]
    )
    await kit.refuse(
      "Climb",
      in: game,
      with: narrator,
      as: ReviewDown(),
      die: FakeDie([9]),
      reviewer: ScriptReviewer(
        [.changes([], evidence: "")],
        rulings: [nil]
      )
    )
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertTrue(pending.corrected)
    XCTAssertEqual(pending.stages.count, 3)
    let reviewer = ScriptReviewer([
      .changes([], evidence: ""),
    ])
    try await kit.runner(
      narrator, reviewer: reviewer
    )
    .resume(game)
    XCTAssertEqual(
      game.save?.log.last?.effects,
      [.gainGold(1), .hurt(2), .heal(2)]
    )
    XCTAssertNil(game.save?.pending)
    let reviewed = await narrator.reviewed
    XCTAssertEqual(reviewed.count, 1)
    let disputes = await reviewer.disputes
    XCTAssertEqual(disputes.count, 1)
  }

  /// After a correction, an answer to the
  /// reviewer's question doesn't buy the
  /// narrator a second one: the judge
  /// settles the turn.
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
    try await runner.submit(
      "The left", in: game
    )
    let reviewed = await narrator.reviewed
    XCTAssertEqual(reviewed.count, 1)
    let disputes = await reviewer.disputes
    XCTAssertEqual(
      disputes.first?.turn.answers,
      ["The left"]
    )
    XCTAssertNil(game.save?.pending)
    XCTAssertEqual(
      game.save?.log.last?.effects, []
    )
  }

  /// At full health a heal and a hurt of
  /// two lose two: a reading of no change
  /// doesn't agree, so the judge settles
  /// it, here keeping the review's.
  func testCappedHealIsAChange()
    async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator([
      .stage(
        action: "rest",
        effects: [.heal(2), .hurt(2)]
      ),
      .finish(kit.done),
    ])
    let reviewer = ScriptReviewer(
      [
        .changes([], evidence: ""),
        .changes([], evidence: ""),
      ],
      rulings: [.review]
    )
    try await kit.runner(
      narrator, reviewer: reviewer
    )
    .play("Rest", in: game)
    XCTAssertEqual(game.save?.health, 10)
    XCTAssertEqual(
      game.save?.log.last?.effects, []
    )
    let disputes = await reviewer.disputes
    XCTAssertEqual(
      disputes.first?.told,
      [.heal(2), .hurt(2)]
    )
  }

  func testAgreementFollowsTheLedger() {
    let save = Save.start()
    let rope = Effect.add(
      item: "rope", count: 1
    )
    XCTAssertTrue(
      save.agrees(
        [.spendGold(2)],
        with: [.spendGold(1), .spendGold(1)]
      )
    )
    XCTAssertTrue(
      save.agrees(
        [rope, arrow],
        with: [arrow, rope]
      )
    )
    XCTAssertFalse(
      save.agrees(
        [.add(item: "Rope", count: 1)],
        with: [rope]
      )
    )
    XCTAssertFalse(
      save.agrees(
        [], with: [.heal(2), .hurt(2)]
      )
    )
    XCTAssertFalse(
      save.agrees(
        [.spendGold(9)],
        with: [.spendGold(9)]
      )
    )
  }
}
