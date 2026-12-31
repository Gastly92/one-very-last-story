@testable import OneVeryLastStory
import XCTest

/// A review whose answer can't be used
/// never keeps a turn from finishing.
@MainActor
final class UnreadReviewTests: XCTestCase {
  private let kit = TurnKit()
  private let spend = Effect.spendGold(2)
  private let paid = "You pay the guard."
  private let silent =
    Refused.silent("the review").note
  private let crowded =
    Refused.crowded("the review").note

  private var end: Step {
    .finish(
      Ending(
        text: [paid],
        suggestions: ["Go"],
        scene: 0
      )
    )
  }

  /// Pays the guard, staging the gold.
  private var narrator: ScriptNarrator {
    ScriptNarrator([
      .stage(
        action: "pay", effects: [spend]
      ),
      end,
    ])
  }

  private var agrees: Review {
    .changes([spend], evidence: paid)
  }

  /// Asked again, the review reads the
  /// turn: it's saved as agreed, with a
  /// note of the answer that didn't fit.
  func testAsksAgain() async throws {
    let game = kit.campaign()
    let reviewer = Fitful([
      .failure(Refused.silent("the review")),
      .success(agrees),
    ])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .agreed)
    XCTAssertEqual(mark?.notes, [silent])
    let asked = await reviewer.asked
    XCTAssertEqual(asked, 2)
  }

  /// Unusable twice, the review is given
  /// up: the turn is saved as the
  /// narrator told it, marked unread,
  /// with both notes.
  func testGoesOnWithout() async throws {
    let game = kit.campaign()
    let reviewer = Fitful([
      .failure(Refused.silent("the review")),
      .failure(
        Refused.crowded("the review")
      ),
    ])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    XCTAssertEqual(
      save.log.last?.text, [paid]
    )
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .unread)
    XCTAssertEqual(
      mark?.notes, [silent, crowded]
    )
    let asked = await reviewer.asked
    XCTAssertEqual(
      asked, TurnRunner.readings
    )
  }

  /// A review that disagreed, then
  /// couldn't be read once the narrator
  /// corrected the turn: the corrected
  /// turn stands, and it still counts as
  /// one the review disagreed with.
  func testAfterCorrection() async throws {
    let game = kit.campaign()
    let fixer = ScriptNarrator(
      [end],
      fixes: [
        Correction(
          effects: [spend], text: [paid]
        ),
      ]
    )
    let reviewer = Fitful([
      .success(agrees),
      .failure(Refused.silent("the review")),
      .failure(Refused.silent("the review")),
    ])
    try await kit
      .runner(fixer, reviewer: reviewer)
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .lapsed)
    XCTAssertEqual(
      mark?.notes, [silent, silent]
    )
    let tally = save.tally.map(\.value)
    XCTAssertEqual(tally.first, "1 of 1")
    XCTAssertEqual(tally[5], "1")
    XCTAssertEqual(
      save.turnRows.first?.notes.first,
      "Keeper disagreed; its second look "
        + "couldn’t be read; narrator’s "
        + "turn kept"
    )
  }

  /// An answer that can't be used, then
  /// none at all: the turn stops, keeping
  /// the note and its draft, and finishes
  /// when asked again.
  func testKeepsNotes() async throws {
    let game = kit.campaign()
    let reviewer = Fitful([
      .failure(Refused.silent("the review")),
      .failure(ReviewDown()),
      .success(agrees),
    ])
    let runner = kit.runner(
      narrator, reviewer: reviewer
    )
    do {
      try await runner.play("Pay", in: game)
      XCTFail("no error")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    let kept = game.save?.pending
    XCTAssertEqual(kept?.refused, [silent])
    XCTAssertEqual(kept?.draft?.text, [paid])
    XCTAssertEqual(kept?.effects, [spend])
    XCTAssertEqual(game.save?.gold, 5)
    try await runner.resume(game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .agreed)
    XCTAssertEqual(mark?.notes, [silent])
  }

  private var request: ReviewRequest {
    ReviewRequest(
      message: "Pay",
      layers: [],
      items: [],
      rolls: [],
      text: [paid],
      answers: []
    )
  }

  /// ChatGPT's review calling `calls`.
  private func live(
    _ calls: [[String]]
  ) -> ChatGPTReviewer {
    ChatGPTReviewer(
      access: FakeAccess(),
      transport: FakeTransport(
        [.models] + calls.map(Reply.answer)
      ),
      preferred: "gpt-test"
    )
  }

  private var twice: [String] {
    [
      SSE.function("report", "{}"),
      SSE.function("ask", "{}"),
    ]
  }

  /// ChatGPT's review that can't be used
  /// says what was sent.
  func testNotes() async {
    let cases: [([String], String)] = [
      ([SSE.text("Fine.")], silent),
      (twice, crowded),
      (
        [SSE.function("report", "{}")],
        // Not quoted: it can name what's
        // hidden.
        "`report`: its arguments don't fit"
      ),
    ]
    for (answer, note) in cases {
      do {
        _ = try await live([answer])
          .review(request)
        XCTFail("no error")
      } catch {
        XCTAssertEqual(
          (error as? Refused)?.note, note
        )
      }
    }
  }

  /// ChatGPT's review calling two tools,
  /// twice: the turn goes on without it.
  func testManyCalls() async throws {
    let game = kit.campaign()
    try await kit
      .runner(
        narrator,
        reviewer: live([twice, twice])
      )
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .unread)
    XCTAssertEqual(
      mark?.notes, [crowded, crowded]
    )
  }

  private func entry(
    _ id: String, _ outcome: Mark.Outcome
  ) -> Entry {
    Entry(
      id: id,
      message: "Go",
      rolls: [],
      text: [],
      effects: [],
      mark: Mark(
        outcome: outcome,
        questions: 0,
        refused: 0,
        waited: Wait()
      )
    )
  }

  /// A turn that went on without its
  /// review says so, and counts as
  /// neither agreed nor disagreed.
  func testTally() {
    var save = Save.start()
    save.log = [
      entry("a", .agreed),
      entry("b", .unread),
    ]
    let tally = save.tally.map(\.value)
    XCTAssertEqual(tally.first, "0 of 1")
    XCTAssertEqual(tally[5], "1")
    XCTAssertEqual(
      save.turnRows.first?.notes.first,
      "Keeper couldn’t be read; narrator’s "
        + "changes kept unreviewed"
    )
  }
}

/// Reviews from a script: each answer is
/// a review or the error it fails with.
private actor Fitful: Reviewer {
  typealias Answer =
    Result<Review, any Error>

  private var answers: [Answer]
  private(set) var asked = 0

  init(_ answers: [Answer]) {
    self.answers = answers
  }

  func review(
    _: ReviewRequest
  ) throws -> Review {
    asked += 1
    return try answers.removeFirst().get()
  }
}
