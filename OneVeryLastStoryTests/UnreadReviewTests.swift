@testable import OneVeryLastStory
import XCTest

/// A review whose answer can't be used
/// never keeps a turn from finishing.
@MainActor
final class UnreadReviewTests: XCTestCase {
  private let kit = TurnKit()

  private var narrator: ScriptNarrator {
    ScriptNarrator([
      .stage(
        action: "pay",
        effects: [.spendGold(2)]
      ),
      .finish(
        Ending(
          text: ["You pay the guard."],
          suggestions: ["Go"],
          scene: 0
        )
      ),
    ])
  }

  /// Asked again, the review reads the
  /// turn: it's saved as agreed, with a
  /// note of the answer that didn't fit.
  func testAsksAgain() async throws {
    let game = kit.campaign()
    let reviewer = Garbled(
      1, then: [.spendGold(2)]
    )
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .agreed)
    XCTAssertEqual(
      mark?.notes, [Refused.silent.note]
    )
    let asked = await reviewer.asked
    XCTAssertEqual(asked, 2)
  }

  /// Unusable twice, the review is given
  /// up: the turn is saved as the
  /// narrator told it, marked unread,
  /// with both notes.
  func testGoesOnWithout() async throws {
    let game = kit.campaign()
    let reviewer = Garbled(2, then: [])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Pay", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 3)
    XCTAssertEqual(
      save.log.last?.text,
      ["You pay the guard."]
    )
    let mark = save.log.last?.mark
    XCTAssertEqual(mark?.outcome, .unread)
    XCTAssertEqual(mark?.notes?.count, 2)
    let asked = await reviewer.asked
    XCTAssertEqual(
      asked, TurnRunner.readings
    )
  }

  /// ChatGPT's review that can't be used
  /// says what was sent.
  func testNotes() async {
    let cases: [(Reply, String)] = [
      (
        .answer([SSE.text("Fine.")]),
        "the review called no tool"
      ),
      (
        .answer(
          [SSE.function("report", "{}")]
        ),
        "`report`: its arguments don't "
          + "fit: {}"
      ),
    ]
    let turn = ReviewRequest(
      message: "Pay",
      layers: [],
      items: [],
      rolls: [],
      text: ["You pay the guard."],
      answers: []
    )
    for (answer, note) in cases {
      let reviewer = ChatGPTReviewer(
        access: FakeAccess(),
        transport: FakeTransport(
          [.models, answer]
        ),
        preferred: "gpt-test"
      )
      do {
        _ = try await reviewer.review(turn)
        XCTFail("no error")
      } catch {
        XCTAssertEqual(
          (error as? Refused)?.note, note
        )
      }
    }
  }

  /// A turn that went on without its
  /// review says so, and doesn't count
  /// as one the review disagreed with.
  func testMark() {
    var save = Save.start()
    save.log = [
      Entry(
        id: "a",
        message: "Go",
        rolls: [],
        text: [],
        effects: [],
        mark: Mark(
          outcome: .unread,
          questions: 0,
          refused: 0,
          waited: Wait()
        )
      ),
    ]
    XCTAssertEqual(
      save.tally.first?.value, "0 of 1"
    )
    XCTAssertEqual(
      save.turnRows.first?.notes.first,
      "Review couldn’t be read; "
        + "narrator’s changes kept"
    )
  }
}

/// A reviewer whose first `bad` answers
/// can't be used; after them it reads
/// `effects`.
private actor Garbled: Reviewer {
  private var bad: Int
  private let effects: [Effect]
  private(set) var asked = 0

  init(_ bad: Int, then effects: [Effect]) {
    self.bad = bad
    self.effects = effects
  }

  func review(
    _: ReviewRequest
  ) throws -> Review {
    asked += 1
    guard bad == 0 else {
      bad -= 1
      throw Refused.silent
    }
    return .changes(effects, evidence: "")
  }
}
