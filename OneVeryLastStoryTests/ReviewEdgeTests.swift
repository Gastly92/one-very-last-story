@testable import OneVeryLastStory
import XCTest

/// The reviewer's questions, review cut
/// short by a discard, and the default
/// correction.
@MainActor
final class ReviewEdgeTests: XCTestCase {
  private let kit = TurnKit()

  /// A question waits for the player; what
  /// the player sends next is the answer,
  /// and goes to the next review.
  func testQuestionThenAnswer()
    async throws {
    let game = kit.campaign()
    let reviewer = ScriptReviewer([
      .unclear("Which pouch?"),
      .changes([], evidence: ""),
    ])
    let runner = kit.runner(
      ScriptNarrator([.finish(kit.done)]),
      reviewer: reviewer
    )
    try await runner.submit("Loot", in: game)
    XCTAssertEqual(
      game.save?.pending?.question,
      "Which pouch?"
    )
    try await runner.resume(game)
    XCTAssertNotNil(game.save?.pending)
    try await runner.submit(
      " The left one ", in: game
    )
    XCTAssertNil(game.save?.pending)
    let requests = await reviewer.requests
    XCTAssertEqual(
      requests.last?.answers,
      ["The left one"]
    )
  }

  /// The reviewer asks at most
  /// `ReviewRequest.questions` times a turn,
  /// counted in the save. Asked again, even
  /// by a new runner (as after reopening),
  /// the turn stays unfinished as saved,
  /// rolls and cost kept, and finishes once
  /// a review reports.
  func testQuestionLimit() async throws {
    let game = kit.campaign()
    let asking = ScriptReviewer(
      Array(
        repeating: .unclear("Which?"),
        count: 3
      )
    )
    try await kit.runner(
      ShootNarrator(),
      FakeDie([12, 3]),
      reviewer: asking
    )
    .play("Shoot", in: game)
    let die = FakeDie([])
    try await kit.runner(
      ShootNarrator(), die, reviewer: asking
    )
    .submit("Left", in: game)
    do {
      try await kit.runner(
        ShootNarrator(),
        die,
        reviewer: asking
      )
      .submit("Right", in: game)
      XCTFail("Asked a third time")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .asked
      )
    }
    let held = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertNil(held.question)
    XCTAssertEqual(
      held.answers, ["Left", "Right"]
    )
    XCTAssertEqual(held.rolls.count, 2)
    XCTAssertEqual(kit.arrows(game), 5)
    try await kit.runner(
      ShootNarrator(), die
    )
    .resume(game)
    XCTAssertNil(game.save?.pending)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(die.rolls, 0)
  }

  func testAnswersNeedAQuestion() async {
    let game = kit.campaign()
    let runner = kit.runner(LoopNarrator())
    for (text, expected) in [
      ("Left", TurnError.noQuestion),
      ("  ", TurnError.empty),
    ] {
      do {
        try await runner.answer(
          text, in: game
        )
        XCTFail("Answered")
      } catch {
        XCTAssertEqual(
          error as? TurnError, expected
        )
      }
    }
  }

  /// Plays a turn held at `gate`, discards
  /// it meanwhile, then lets it go on: what
  /// comes back is stale and changes
  /// nothing.
  private func discardWhileHeld(
    _ runner: TurnRunner,
    gate: Gate
  ) async throws {
    let game = kit.campaign()
    let turn = Task {
      try await runner.play("Go", in: game)
    }
    await gate.reached()
    try kit.runner(LoopNarrator())
      .discard(game)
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
    XCTAssertEqual(game.data, after)
  }

  func testReviewAfterDiscard()
    async throws {
    let gate = Gate()
    let runner = kit.runner(
      ScriptNarrator([.finish(kit.done)]),
      reviewer: GateReviewer(
        answer: .changes([], evidence: ""),
        gate: gate
      )
    )
    try await discardWhileHeld(
      runner, gate: gate
    )
  }

  func testCorrectionAfterDiscard()
    async throws {
    let gate = Gate()
    let runner = kit.runner(
      SlowFixNarrator(
        ending: kit.done, gate: gate
      ),
      reviewer: ScriptReviewer([
        .changes(
          [.gainGold(1)], evidence: ""
        ),
      ])
    )
    try await discardWhileHeld(
      runner, gate: gate
    )
  }

  func testRulingAfterDiscard()
    async throws {
    let gate = Gate()
    let runner = kit.runner(
      ScriptNarrator([.finish(kit.done)]),
      reviewer: SlowJudge(gate: gate)
    )
    try await discardWhileHeld(
      runner, gate: gate
    )
  }

  /// The sample's correction keeps the
  /// turn as written.
  func testKeepingCorrection() async throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "shoot",
        effects: [ShootNarrator.arrow],
        isCost: true
      ),
      Stage(
        action: "loot",
        effects: [.gainGold(1)]
      ),
    ]
    pending.draft = kit.done
    let save = Save.start()
    let fix = try await ModelNarrator
      .sample()
      .reconcile(
        TurnContext(
          save: save,
          pending: pending,
          staged: save,
          telling: Telling()
        ),
        reviewed: [],
        evidence: ""
      )
    XCTAssertEqual(
      fix,
      Correction(
        effects: [.gainGold(1)],
        text: ["Done."]
      )
    )
  }
}
