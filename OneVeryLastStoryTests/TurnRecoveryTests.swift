@testable import OneVeryLastStory
import XCTest

/// Turns cut short, resumed or dropped.
@MainActor
final class TurnRecoveryTests: XCTestCase {
  private let kit = TurnKit()

  private let full = CocoaError(
    .fileWriteOutOfSpace
  )

  /// Cut off saving the shot: that roll was
  /// never shown, so resuming rolls it
  /// again, and the arrow is spent once.
  func testCutBeforeShotSaved()
    async throws {
    let game = kit.campaign()
    kit.store.failing = [3]
    let first = FakeDie([15, 2])
    await kit.refuse(
      "Sneak and shoot",
      in: game,
      with: ShootNarrator(),
      as: full,
      die: first
    )
    XCTAssertEqual(first.rolls, 2)
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertEqual(
      pending.rolls.map(\.result), [15]
    )
    XCTAssertTrue(pending.stages.isEmpty)
    let next = FakeDie([18])
    try await kit
      .runner(ShootNarrator(), next)
      .resume(game)
    XCTAssertEqual(next.rolls, 1)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(
      game.save?.log.last?.rolls
        .map(\.result),
      [15, 18]
    )
  }

  /// Cut off committing: the draft was
  /// saved, so resuming reviews it again,
  /// reuses both saved rolls and spends the
  /// arrow once.
  func testCutAtCommit() async throws {
    let game = kit.campaign()
    kit.store.failing = [5]
    await kit.refuse(
      "Sneak and shoot",
      in: game,
      with: ShootNarrator(),
      as: full,
      die: FakeDie([15, 3])
    )
    XCTAssertEqual(kit.arrows(game), 5)
    XCTAssertEqual(
      game.save?.pending?.rolls.count, 2
    )
    XCTAssertEqual(
      game.save?.pending?.draft?.text,
      ["Miss."]
    )
    let none = FakeDie([])
    try await kit
      .runner(ShootNarrator(), none)
      .resume(game)
    XCTAssertEqual(none.rolls, 0)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(
      game.save?.log.last?.text, ["Miss."]
    )
  }

  /// A turn that can't even start leaves the
  /// save as it was.
  func testFailedStartChangesNothing()
    async {
    let game = kit.campaign()
    let before = game.data
    kit.store.failing = [1]
    await kit.refuse(
      "Go",
      in: game,
      with: ShootNarrator(),
      as: full
    )
    XCTAssertEqual(game.data, before)
  }

  func testStaleTurnIsNotCommitted() async {
    let game = kit.campaign()
    var save = Save.start()
    save.revision = 2
    save.pending = Pending(
      id: "old", start: 1, message: "Go"
    )
    game.keep(save)
    let script = ScriptNarrator([
      .finish(kit.done),
    ])
    do {
      try await kit.runner(script)
        .resume(game)
      XCTFail("Committed a stale turn")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .stale
      )
    }
    XCTAssertEqual(game.save, save)
  }

  func testNothingToResume() async {
    do {
      try await kit.runner(ShootNarrator())
        .resume(kit.campaign())
      XCTFail("Resumed nothing")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .noTurn
      )
    }
  }

  func testDiscard() throws {
    let game = kit.campaign()
    let runner = kit.runner(ShootNarrator())
    XCTAssertThrowsError(
      try runner.discard(game)
    ) {
      XCTAssertEqual(
        $0 as? TurnError, .noTurn
      )
    }
    var save = try XCTUnwrap(game.save)
    save.pending = Pending(
      id: "new", start: 0, message: "Go"
    )
    game.keep(save)
    try runner.discard(game)
    XCTAssertNil(game.save?.pending)
    save.pending?.rolls = [
      Roll(
        action: "a",
        label: "A",
        target: 1,
        result: 1
      ),
    ]
    game.keep(save)
    XCTAssertThrowsError(
      try runner.discard(game)
    ) {
      XCTAssertEqual(
        $0 as? TurnError, .rolled
      )
    }
  }

  /// Plays a turn whose narrator is held,
  /// runs `meanwhile`, then lets the
  /// narrator answer: the answer is stale,
  /// so it can't roll or write the save.
  private func hold(
    _ meanwhile: @MainActor (Campaign)
      async throws -> Void
  ) async throws {
    let game = kit.campaign()
    let gate = Gate()
    let die = FakeDie([9])
    let runner = kit.runner(
      GateNarrator(
        step: kit.shot, gate: gate
      ),
      die
    )
    let turn = Task {
      try await runner.play(
        "Shoot", in: game
      )
    }
    await gate.reached()
    try await meanwhile(game)
    let after = game.data
    await gate.open()
    do {
      try await turn.value
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .stale
      )
    }
    XCTAssertEqual(die.rolls, 0)
    XCTAssertEqual(game.data, after)
  }

  /// Discarded while the narrator answered.
  func testAnswerAfterDiscard()
    async throws {
    try await hold { game in
      try kit.runner(LoopNarrator())
        .discard(game)
      XCTAssertNil(game.save?.pending)
    }
  }

  /// Replaced by a newer turn while the
  /// narrator answered.
  func testAnswerAfterNewTurn()
    async throws {
    try await hold { game in
      let runner = kit.runner(
        ScriptNarrator([.finish(kit.done)])
      )
      try runner.discard(game)
      try await runner.play("Go", in: game)
      XCTAssertEqual(game.save?.revision, 1)
    }
  }
}
