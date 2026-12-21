@testable import OneVeryLastStory
import XCTest

/// Turns from start to finish.
@MainActor
final class TurnRunnerTests: XCTestCase {
  private let kit = TurnKit()

  func testStoppedBeforeShooting()
    async throws {
    let game = kit.campaign()
    let die = FakeDie([5])
    try await kit
      .runner(ShootNarrator(), die)
      .play(" Sneak and shoot ", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(kit.arrows(game), 5)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.revision, 1)
    let entry = try XCTUnwrap(save.log.last)
    XCTAssertEqual(entry.id, "turn")
    XCTAssertEqual(
      entry.message, "Sneak and shoot"
    )
    XCTAssertEqual(
      entry.text, ["The guard stops you."]
    )
    XCTAssertTrue(entry.effects.isEmpty)
    XCTAssertEqual(save.suggestions, ["Run"])
  }

  func testMissSpendsOneArrow()
    async throws {
    let game = kit.campaign()
    let die = FakeDie([15, 3])
    try await kit
      .runner(ShootNarrator(), die)
      .play("Sneak and shoot", in: game)
    XCTAssertEqual(kit.arrows(game), 4)
    let entry = try XCTUnwrap(
      game.save?.log.last
    )
    XCTAssertEqual(
      entry.rolls.map(\.result), [15, 3]
    )
    XCTAssertEqual(entry.text, ["Miss."])
    XCTAssertEqual(
      entry.effects, [ShootNarrator.arrow]
    )
  }

  func testHitSpendsOneArrow() async throws {
    let game = kit.campaign()
    let die = FakeDie([15, 20])
    try await kit
      .runner(ShootNarrator(), die)
      .play("Sneak and shoot", in: game)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(
      game.save?.log.last?.text, ["Hit."]
    )
  }

  /// With no arrow the shot isn't rolled;
  /// the sneak roll stays saved.
  func testNoArrowNoShot() async {
    let game = Campaign.sample(at: .now)
    let die = FakeDie([15])
    do {
      try await kit
        .runner(ShootNarrator(), die)
        .play("Sneak and shoot", in: game)
      XCTFail("Shot with no arrow")
    } catch {
      XCTAssertEqual(
        error as? LedgerError,
        .missing("arrow")
      )
    }
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(
      game.save?.pending?.rolls.count, 1
    )
  }

  /// A step repeated (the same stage or roll
  /// again) takes effect once.
  func testRepeatedStepsCountOnce()
    async throws {
    let game = kit.campaign()
    let loot = Step.stage(
      action: "loot", effects: [.gainGold(3)]
    )
    let pick = Step.roll(
      Request(
        action: "pick",
        label: "Pick",
        target: 5
      )
    )
    let die = FakeDie([9])
    let script = ScriptNarrator([
      loot, loot, pick, pick,
      .finish(kit.done),
    ])
    try await kit.runner(script, die)
      .play("Loot", in: game)
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(game.save?.gold, 8)
  }

  /// Changes staged under a roll's action
  /// don't pay its cost: both are spent.
  func testStageDoesNotPayCost()
    async throws {
    let game = kit.campaign()
    let arrow = ShootNarrator.arrow
    let script = ScriptNarrator([
      .stage(
        action: "shoot", effects: [arrow]
      ),
      kit.shot,
      .finish(kit.done),
    ])
    try await kit
      .runner(script, FakeDie([9]))
      .play("Shoot", in: game)
    XCTAssertEqual(kit.arrows(game), 3)
  }

  /// With no arrows, an empty stage under
  /// the shot's action can't buy a roll.
  func testEmptyStageThenCostlyRoll() async {
    let game = Campaign.sample(
      at: .distantPast
    )
    let script = ScriptNarrator([
      .stage(action: "shoot", effects: []),
      kit.shot,
    ])
    let die = FakeDie([9])
    await kit.refuse(
      "Shoot",
      in: game,
      with: script,
      as: LedgerError.missing("arrow"),
      die: die
    )
    XCTAssertEqual(die.rolls, 0)
  }

  /// A roll with no cost stages nothing, so
  /// its action's changes still stage.
  func testFreeRollThenStage() async throws {
    let game = kit.campaign()
    let script = ScriptNarrator([
      .roll(
        Request(
          action: "pick",
          label: "Pick",
          target: 5
        )
      ),
      .stage(
        action: "pick",
        effects: [.gainGold(3)]
      ),
      .finish(kit.done),
    ])
    try await kit
      .runner(script, FakeDie([9]))
      .play("Pick", in: game)
    XCTAssertEqual(game.save?.gold, 8)
  }

  func testProblem() async {
    let failed = await TurnRunner.run {
      throw TurnError.busy
    }
    let busy = "TurnError.busy"
    XCTAssertEqual(failed, .failed(busy))
    XCTAssertEqual(failed?.detail, busy)
    XCTAssertNil(TurnProblem.refused.detail)
    let errors: [ChatGPTError] = [
      .signedOut, .refused, .usageLimit,
      .unavailable, .notAllowed, .cutOff,
    ]
    let problems: [TurnProblem] = [
      .signedOut, .refused, .usageLimit,
      .unavailable, .notAllowed,
      .failed("ChatGPTError.cutOff"),
    ]
    for (error, problem) in zip(
      errors, problems
    ) {
      let stopped = await TurnRunner.run {
        throw error
      }
      XCTAssertEqual(stopped, problem)
    }
    // Each says something of its own.
    let messages = Set(
      problems.map(\.message)
    )
    XCTAssertEqual(messages.count, 6)
    let done = await TurnRunner.run {
      // Nothing to do: it succeeds.
    }
    XCTAssertNil(done)
  }

  func testRefusedStage() async {
    let script = ScriptNarrator([
      .stage(
        action: "buy",
        effects: [.spendGold(9)]
      ),
    ])
    await kit.refuse(
      "Buy",
      in: kit.campaign(),
      with: script,
      as: LedgerError.missing("gold")
    )
  }

  func testEndlessTurnStops() async {
    await kit.refuse(
      "Wait",
      in: kit.campaign(),
      with: LoopNarrator(),
      as: TurnError.endless
    )
  }

  func testRefusedTurns() async throws {
    let game = kit.campaign()
    let shoot = ShootNarrator()
    await kit.refuse(
      " \n",
      in: game,
      with: shoot,
      as: TurnError.empty
    )
    var save = try XCTUnwrap(game.save)
    save.pending = Pending(
      id: "p", start: 0, message: "Go"
    )
    game.keep(save)
    await kit.refuse(
      "Again",
      in: game,
      with: shoot,
      as: TurnError.busy
    )
    game.data = SeedData.unreadable
    await kit.refuse(
      "Go",
      in: game,
      with: shoot,
      as: TurnError.unreadable
    )
    XCTAssertEqual(kit.store.saves, 0)
    XCTAssertEqual(
      game.data, SeedData.unreadable
    )
  }
}
