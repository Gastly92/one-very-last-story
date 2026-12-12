@testable import OneVeryLastStory
import XCTest

/// The reviewer's questions, review cut
/// short by a discard, the default
/// correction, and comparing changes.
@MainActor
final class ReviewEdgeTests: XCTestCase {
  private let kit = TurnKit()

  /// A question waits for the player; the
  /// answer goes to the next review.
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
    try await runner.play("Loot", in: game)
    XCTAssertEqual(
      game.save?.pending?.question,
      "Which pouch?"
    )
    try await runner.resume(game)
    XCTAssertNotNil(game.save?.pending)
    try await runner.answer(
      " The left one ", in: game
    )
    XCTAssertNil(game.save?.pending)
    let requests = await reviewer.requests
    XCTAssertEqual(
      requests.last?.answers,
      ["The left one"]
    )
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

  /// The default correction keeps the turn
  /// as written.
  func testKeepingCorrection() {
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
    let fix = SampleNarrator().reconcile(
      TurnContext(
        save: save,
        pending: pending,
        staged: save
      ),
      Mismatch(
        proposed: [],
        reviewed: [],
        evidence: ""
      )
    )
    XCTAssertEqual(
      fix,
      Correction(
        effects: [.gainGold(1)],
        text: ["Done."]
      )
    )
  }

  func testNetComparesResults() {
    XCTAssertEqual(
      Net([.spendGold(1), .spendGold(1)]),
      Net([.spendGold(2)])
    )
    XCTAssertEqual(
      Net([.add(item: "Rope", count: 1)]),
      Net([.add(item: " rope", count: 1)])
    )
    XCTAssertEqual(
      Net([
        .add(item: "rope", count: 1),
        .use(item: "rope", count: 1),
        .hurt(2),
        .heal(2),
        .gainGold(3),
        .spendGold(3),
      ]),
      Net([])
    )
    XCTAssertNotEqual(
      Net([.hurt(1)]), Net([.heal(1)])
    )
  }
}
