@testable import OneVeryLastStory
import XCTest

/// A clock a second later each reading,
/// so each timed step takes one second.
@MainActor
private final class Ticker {
  private let start = Moment.now
  private var ticks = 0

  func now() -> Moment {
    ticks += 1
    return start.advanced(
      by: .seconds(ticks)
    )
  }
}

/// Reads a coin the narrator never
/// staged, and can't rule: its answer
/// calls no tool.
private struct MuteJudge: Reviewer {
  func review(_: ReviewRequest) -> Review {
    .changes([.gainGold(1)], evidence: "")
  }

  func judge(_: Dispute) throws -> Ruling {
    throw ReviewError.noCall
  }
}

/// Turn markers: each finished turn keeps
/// how its review came out, what was
/// asked and refused, and the wait.
@MainActor
final class MarkTests: XCTestCase {
  private let kit = TurnKit()
  private let gold = Review.changes(
    [.gainGold(1)], evidence: "A coin."
  )

  private func runner(
    _ narrator: any Narrator,
    _ reviewer: any Reviewer,
    patience: Int = 0
  ) -> TurnRunner {
    TurnRunner(
      narrator: narrator,
      reviewer: reviewer,
      store: kit.store,
      patience: patience,
      now: Ticker().now,
      roll: FakeDie([]).roll
    ) { "turn" }
  }

  /// Plays a turn that just ends, read by
  /// `reviewer`, and gives its mark.
  private func play(
    _ reviewer: ScriptReviewer,
    fixes: [Correction] = []
  ) async throws -> Mark {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      [.finish(kit.done)], fixes: fixes
    )
    try await runner(narrator, reviewer)
      .play("Look", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    return try XCTUnwrap(save.log.last?.mark)
  }

  private func waited(
    _ telling: Double,
    _ reviewing: Double,
    judge: Double? = nil
  ) -> Wait {
    Wait(
      telling: telling,
      reviewing: reviewing,
      judging: judge
    )
  }

  /// A review that agrees: one step told,
  /// one review.
  func testAgreed() async throws {
    let reviewer = ScriptReviewer(
      [.changes([], evidence: "")]
    )
    let mark = try await play(reviewer)
    XCTAssertEqual(
      mark,
      Mark(
        outcome: .agreed,
        questions: 0,
        refused: 0,
        waited: waited(1, 1)
      )
    )
  }

  /// The narrator's correction settles
  /// it: a review, the correction and the
  /// second review are the wait.
  func testCorrected() async throws {
    let fix = Correction(
      effects: [.gainGold(1)],
      text: ["Done."]
    )
    let mark = try await play(
      ScriptReviewer([gold, gold]),
      fixes: [fix]
    )
    XCTAssertEqual(mark.outcome, .corrected)
    XCTAssertEqual(mark.revised, .changes)
    XCTAssertEqual(mark.waited, waited(1, 3))
  }

  /// The narrator keeps its turn, and the
  /// judge its changes: the ruling is
  /// part of the wait.
  func testJudgeKeepsNarrator()
    async throws {
    let mark = try await play(
      ScriptReviewer([gold, gold])
    )
    XCTAssertEqual(mark.outcome, .narrator)
    XCTAssertNil(mark.revised)
    XCTAssertEqual(
      mark.waited, waited(1, 4, judge: 1)
    )
  }

  /// A ruling that can't be used (no
  /// tool call), or for a reading that
  /// can't be staged (99 gold spent),
  /// keeps the narrator's changes, marked
  /// as the fallback it is.
  func testJudgeCantRule() async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      [.finish(kit.done)]
    )
    try await runner(narrator, MuteJudge())
      .play("Look", in: game)
    XCTAssertEqual(
      game.save?.log.last?.mark?.outcome,
      .fallback
    )
    XCTAssertEqual(game.save?.gold, 5)
    let broke = Review.changes(
      [.spendGold(99)], evidence: ""
    )
    let mark = try await play(
      ScriptReviewer(
        [broke, broke], rulings: [.review]
      )
    )
    XCTAssertEqual(mark.outcome, .fallback)
  }

  /// A correction that can't be used and
  /// a judge that can't be reached: read
  /// again, the review agrees with the
  /// turn as written, which no correction
  /// changed.
  func testAgreesOnASecondLook()
    async throws {
    let game = kit.campaign()
    let fix = Correction(
      effects: [.spendGold(99)],
      text: ["Done."]
    )
    let narrator = ScriptNarrator(
      [.finish(kit.done)], fixes: [fix]
    )
    let reviewer = ScriptReviewer(
      [gold, .changes([], evidence: "")],
      rulings: [nil]
    )
    let turns = runner(narrator, reviewer)
    do {
      try await turns.play("Look", in: game)
      XCTFail("The judge was down")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    let spent = game.save?.pending
    XCTAssertEqual(spent?.corrected, true)
    XCTAssertEqual(spent?.fixed, false)
    try await turns.resume(game)
    let mark = game.save?.log.last?.mark
    XCTAssertEqual(mark?.outcome, .reread)
    XCTAssertEqual(
      mark?.waited, waited(1, 3)
    )
    XCTAssertEqual(game.save?.gold, 5)
  }

  /// A step the turn already took adds
  /// its wait, and nothing else: one coin,
  /// not two.
  func testTimesARepeatedStep()
    async throws {
    let game = kit.campaign()
    let loot = Step.stage(
      action: "loot",
      effects: [.gainGold(1)]
    )
    let narrator = ScriptNarrator(
      [loot, loot, .finish(kit.done)]
    )
    try await runner(
      narrator, ScriptReviewer([gold])
    )
    .play("Loot", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(save.gold, 6)
    XCTAssertEqual(
      save.log.last?.effects, [.gainGold(1)]
    )
    XCTAssertEqual(
      save.log.last?.mark?.waited,
      waited(3, 1)
    )
  }

  /// The judge takes the review's changes.
  func testJudgeTakesReview() async throws {
    let mark = try await play(
      ScriptReviewer(
        [gold, gold], rulings: [.review]
      )
    )
    XCTAssertEqual(mark.outcome, .review)
    XCTAssertEqual(
      mark.waited, waited(1, 4, judge: 1)
    )
  }

  /// A refused step and a question are
  /// counted, and their waits kept across
  /// the turn's saves.
  func testCountsStepsAndQuestions()
    async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      [
        .stage(
          action: "buy",
          effects: [.spendGold(9)]
        ),
        .finish(kit.done),
      ]
    )
    let reviewer = ScriptReviewer(
      [
        .unclear("Which?"),
        .changes([], evidence: ""),
      ]
    )
    let turns = runner(
      narrator, reviewer, patience: 1
    )
    try await turns.play("Buy", in: game)
    XCTAssertEqual(
      game.save?.pending?.waited,
      waited(2, 1)
    )
    try await turns.answer(
      "This one", in: game
    )
    XCTAssertEqual(
      game.save?.log.last?.mark,
      Mark(
        outcome: .agreed,
        questions: 1,
        refused: 1,
        waited: waited(2, 2),
        notes: [
          "`change` (Gold −9): the sheet "
            + "has no gold, or not that "
            + "much",
        ]
      )
    )
  }
}
