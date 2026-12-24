@testable import OneVeryLastStory
import XCTest

/// A clock a second later each reading,
/// so each timed step takes one second.
@MainActor
private final class Ticker {
  private var ticks = 0.0

  func now() -> Date {
    ticks += 1
    return Date(
      timeIntervalSince1970: ticks
    )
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
    _ reviewing: Double
  ) -> Wait {
    Wait(
      telling: telling, reviewing: reviewing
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
    XCTAssertEqual(mark.waited, waited(1, 4))
  }

  /// The judge takes the review's changes.
  func testJudgeTakesReview() async throws {
    let mark = try await play(
      ScriptReviewer(
        [gold, gold], rulings: [.review]
      )
    )
    XCTAssertEqual(mark.outcome, .review)
    XCTAssertEqual(mark.waited, waited(1, 4))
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
        waited: waited(2, 2)
      )
    )
  }
}
