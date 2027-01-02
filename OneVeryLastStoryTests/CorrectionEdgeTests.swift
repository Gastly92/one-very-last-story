@testable import OneVeryLastStory
import XCTest

/// ChatGPT's correction, at its edges: it
/// reads the player's answers, a rewrite
/// keeps each roll where it showed, and an
/// answer it can't use spends its one try.
@MainActor
final class CorrectionEdgeTests: XCTestCase {
  private let kit = TurnKit()
  private let arrow = ShootNarrator.arrow
  private let told = "It misses. You "
    + "pocket 2 gold."

  /// The review: the arrow, plus `more`.
  private func reading(
    _ more: [Effect] = []
  ) -> Review {
    .changes(
      [arrow] + more,
      evidence: "You pocket 2 gold."
    )
  }

  /// A shot that misses, with the gold
  /// told but not staged, then `fix`.
  private func replies(
    _ fix: Reply
  ) -> FakeTransport {
    FakeTransport(
      [
        .models,
        .answer([SSE.call(kit.shot)]),
        .answer(
          [
            SSE.text(told),
            SSE.call(.finish(kit.done)),
          ]
        ),
        fix,
      ]
    )
  }

  /// The player's answer to the review's
  /// question reaches the correction.
  func testAnswersReachIt() async throws {
    let game = kit.campaign()
    let transport = replies(
      Reply.correct(
        #"{"effects": [{"kind": "add", "#
          + #""item": "gold", "#
          + #""amount": 2}]}"#
      )
    )
    let runner = kit.runner(
      kit.chatGPT(transport),
      FakeDie([3]),
      reviewer: ScriptReviewer(
        [
          .unclear("Which pouch?"),
          reading([.gainGold(2)]),
          reading([.gainGold(2)]),
        ]
      )
    )
    try await runner.submit(
      "Shoot", in: game
    )
    XCTAssertEqual(
      game.save?.pending?.question,
      "Which pouch?"
    )
    try await runner.submit(
      "The left pouch", in: game
    )
    XCTAssertNil(game.save?.pending)
    XCTAssertEqual(game.save?.gold, 7)
    let sent = await transport.replies
      .requests
    let prompt = try XCTUnwrap(sent.last)
      .prompt()
    XCTAssertTrue(
      prompt.contains(
        "check's questions: The left pouch"
      ),
      prompt
    )
  }

  /// Sneak, then shoot: a rewrite that
  /// splits the first part keeps the sneak
  /// before the slip past, and the shot
  /// before the miss.
  func testRewriteKeepsRollOrder()
    async throws {
    let game = kit.campaign()
    let rewrite = #"["You creep.\n\n"#
      + #"The guard yawns.", "#
      + #""You slip past.", "It misses."]"#
    try await kit.runner(
      sneakThenShoot(rewrite),
      FakeDie([15, 3]),
      reviewer: ScriptReviewer(
        [reading([.gainGold(2)]), reading()]
      )
    )
    .play("Shoot", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      try save.told(after: "Shoot"),
      [
        "You creep.",
        "The guard yawns.",
        "Sneak: rolled 15, needed 10: "
          + "success",
        "You slip past.",
        "Shoot: rolled 3, needed 5: "
          + "failure",
        "It misses.",
      ]
    )
    XCTAssertEqual(
      save.log.last?.rolls.map(\.after),
      [2, 3]
    )
  }

  /// A ChatGPT narrator that sneaks, then
  /// shoots, telling a paragraph before
  /// each roll and the miss and gold after,
  /// then rewrites the text as `rewrite`
  /// (`correct`'s parts, JSON).
  private func sneakThenShoot(
    _ rewrite: String
  ) -> ModelNarrator {
    let sneak = Step.roll(
      Request(
        action: "sneak",
        label: "Sneak",
        target: 10
      )
    )
    let steps: [(String, Step)] = [
      ("You sneak.", sneak),
      ("You slip past.", kit.shot),
      (told, .finish(kit.done)),
    ]
    let answers = steps.map {
      Reply.answer(
        [SSE.text($0.0), SSE.call($0.1)]
      )
    }
    let fix = Reply.correct(
      #"{"effects": [], "#
        + #""text": \#(rewrite)}"#
    )
    return kit.chatGPT(
      FakeTransport(
        [.models] + answers + [fix]
      )
    )
  }

  /// An answer with no correction spends
  /// the one try: the turn stays as drafted
  /// and goes to the judge. With the judge
  /// unreachable, finishing it later, after
  /// reopening, reviews it again and asks
  /// the judge, not the narrator; here it
  /// keeps the review's gold.
  func testUnusableAnswer() async throws {
    let game = kit.campaign()
    let transport = replies(
      .answer([SSE.text("Hmm.")])
    )
    let narrator = kit.chatGPT(transport)
    await kit.refuse(
      "Shoot",
      in: game,
      with: narrator,
      as: ReviewDown(),
      die: FakeDie([3]),
      reviewer: ScriptReviewer(
        [reading([.gainGold(2)])],
        rulings: [nil]
      )
    )
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertTrue(pending.corrected)
    XCTAssertEqual(
      pending.draft?.text, [told]
    )
    XCTAssertEqual(
      pending.effects, [arrow]
    )
    let reviewer = ScriptReviewer(
      [reading([.gainGold(2)])],
      rulings: [.review]
    )
    try await kit.runner(
      narrator, reviewer: reviewer
    )
    .resume(game)
    XCTAssertEqual(game.save?.gold, 7)
    XCTAssertEqual(kit.arrows(game), 4)
    let reviews = await reviewer.requests
    XCTAssertEqual(reviews.count, 1)
    let sent = await transport.replies
      .requests
    XCTAssertEqual(sent.count, 4)
  }

  /// A rewrite with no words keeps the
  /// text as told.
  func testEmptyRewrite() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.draft = kit.done
    let save = Save.start()
    let fix = try ChatGPTModel.correction(
      ToolCall(
        name: "correct",
        arguments: Data(
          #"{"effects": [], "text": [" "]}"#
            .utf8
        )
      ),
      of: TurnContext(
        save: save,
        pending: pending,
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertEqual(
      fix,
      Correction(
        effects: [],
        text: ["Done."],
        paid: []
      )
    )
  }
}
