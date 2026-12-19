@testable import OneVeryLastStory
import XCTest

/// The narrator on ChatGPT corrects a turn
/// its review read differently, once, with
/// fake answers: what it asks, what it
/// reads back, and live turns it settles
/// or leaves to the judge.
@MainActor
final class LiveCorrectionTests: XCTestCase {
  private let kit = TurnKit()
  private let arrow = ShootNarrator.arrow
  private let told = "It misses. You "
    + "pocket 2 gold."

  /// Two gold found.
  private let gold = #"[{"kind": "#
    + #""add", "item": "gold", "#
    + #""amount": 2}]"#

  /// A ChatGPT narrator, on `transport`,
  /// that shoots, tells the miss and the
  /// gold (without staging it), then
  /// corrects the turn with `fix`.
  private func shooter(
    _ fix: Reply
  ) -> (ModelNarrator, FakeTransport) {
    let transport = FakeTransport(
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
    let narrator = kit.chatGPT(transport)
    return (narrator, transport)
  }

  /// The review: the arrow, plus `more`.
  private func reading(
    _ more: [Effect] = []
  ) -> Review {
    .changes(
      [arrow] + more,
      evidence: "You pocket 2 gold."
    )
  }

  /// The narrator stages the gold it told
  /// but forgot, the turn is reviewed again
  /// and saved, and nothing is rolled again.
  func testCorrectsChanges() async throws {
    let game = kit.campaign()
    let (narrator, transport) = shooter(
      Reply.correct(
        #"{"effects": \#(gold)}"#
      )
    )
    let die = FakeDie([3])
    let reviewer = ScriptReviewer(
      [
        reading([.gainGold(2)]),
        reading([.gainGold(2)]),
      ]
    )
    try await kit.runner(
      narrator, die, reviewer: reviewer
    )
    .play("Shoot", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.gold, 7)
    XCTAssertEqual(kit.arrows(game), 4)
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(
      save.log.last?.effects,
      [arrow, .gainGold(2)]
    )
    XCTAssertEqual(
      save.log.last?.text, [told]
    )
    let sent = await transport.replies
      .requests
    try check(XCTUnwrap(sent.last))
  }

  /// The narrator rewrites its text (blank
  /// paragraphs dropped), and the review
  /// reads the new text.
  func testCorrectsText() async throws {
    let game = kit.campaign()
    let text = #"It misses.\n\n \n\n"#
      + #"The guard runs."#
    let (narrator, _) = shooter(
      Reply.correct(
        #"{"effects": [], "#
          + #""text": ["", "\#(text)"]}"#
      )
    )
    let reviewer = ScriptReviewer(
      [reading([.gainGold(2)]), reading()]
    )
    try await kit.runner(
      narrator,
      FakeDie([3]),
      reviewer: reviewer
    )
    .play("Shoot", in: game)
    let rewritten = [
      "It misses.", "The guard runs.",
    ]
    XCTAssertEqual(
      game.save?.log.last?.text, rewritten
    )
    XCTAssertEqual(game.save?.gold, 5)
    let asked = await reviewer.requests
    XCTAssertEqual(
      asked.map(\.text), [[told], rewritten]
    )
  }

  /// A correction the review still reads
  /// differently goes to the judge; while
  /// it can't be reached, the turn is kept
  /// as corrected and not saved.
  func testStillDisagreeing() async throws {
    let game = kit.campaign()
    let (narrator, _) = shooter(
      Reply.correct(
        #"{"effects": [], "text": "#
          + #"["", "It misses."]}"#
      )
    )
    await kit.refuse(
      "Shoot",
      in: game,
      with: narrator,
      as: ReviewDown(),
      die: FakeDie([3]),
      reviewer: ScriptReviewer(
        [
          reading([.gainGold(2)]),
          reading([.gainGold(2)]),
        ],
        rulings: [nil]
      )
    )
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertTrue(pending.corrected)
    XCTAssertEqual(
      pending.draft?.text, ["It misses."]
    )
    XCTAssertEqual(game.save?.log.count, 0)
    XCTAssertEqual(game.save?.gold, 5)
  }

  /// A correction that fails saves
  /// nothing, so trying again corrects
  /// again.
  func testFailedCorrection() async throws {
    let game = kit.campaign()
    let (narrator, _) = shooter(
      .failed(503)
    )
    await kit.refuse(
      "Shoot",
      in: game,
      with: narrator,
      as: ChatGPTError.unavailable,
      die: FakeDie([3]),
      reviewer: ScriptReviewer(
        [reading([.gainGold(2)])]
      )
    )
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertFalse(pending.corrected)
    XCTAssertEqual(
      pending.draft?.text, [told]
    )
  }

  /// Answers that give no correction.
  func testFailures() async {
    await refuse(
      .answer([SSE.text("Fine.")]),
      as: ReviewError.noCall
    )
    await refuse(
      .failed(429),
      as: ChatGPTError.usageLimit
    )
    await refuse(
      .answer(
        [SSE.function("report", "{}")]
      ),
      as: ToolError.unknown("report")
    )
    await refuse(
      Reply.correct(#"{"text": ["Hi"]}"#),
      as: ToolError.invalid("correct")
    )
    // One part (no rolls), not two.
    await refuse(
      Reply.correct(
        #"{"effects": [], "#
          + #""text": ["A", "B"]}"#
      ),
      as: ToolError.invalid("correct")
    )
    await refuse(
      Reply.correct(
        #"{"effects": [{"kind": "fly", "#
          + #""amount": 1}]}"#
      ),
      as: ToolError.invalid("fly")
    )
  }

  /// Corrects a shot turn with `answer`,
  /// expecting `expected`.
  private func refuse<Expected>(
    _ answer: Reply,
    as expected: Expected,
    line: UInt = #line
  ) async where Expected: Error & Equatable {
    let model = ChatGPTModel(
      access: FakeAccess(),
      transport: FakeTransport(
        [.models, answer]
      )
    )
    var pending = Pending(
      id: "t", start: 0, message: "Shoot"
    )
    pending.draft = kit.done
    let save = Save.start()
    do {
      _ = try await model.correct(
        TurnContext(
          save: save,
          pending: pending,
          staged: save,
          telling: Telling()
        ),
        reviewed: [],
        evidence: ""
      )
      XCTFail("no error", line: line)
    } catch {
      XCTAssertEqual(
        error as? Expected,
        expected,
        line: line
      )
    }
  }
}

/// The correction request: streamed,
/// unstored, with only `correct`, and the
/// turn, its settled cost, its changes
/// and the review's reading.
private func check(
  _ request: URLRequest
) throws {
  let body = try request.json()
  XCTAssertEqual(
    body["model"] as? String, "gpt-test"
  )
  XCTAssertEqual(
    body["store"] as? Bool, false
  )
  XCTAssertEqual(
    body["stream"] as? Bool, true
  )
  XCTAssertEqual(
    body["instructions"] as? String,
    ChatGPT.correcting
  )
  let tools = body["tools"]
    as? [[String: Any]]
  let fix = try XCTUnwrap(tools?.first)
  XCTAssertEqual(
    fix["name"] as? String,
    ChatGPT.namespace
  )
  let functions = fix["tools"]
    as? [[String: Any]]
  XCTAssertEqual(
    functions?.compactMap {
      $0["name"] as? String
    },
    ["correct"]
  )
  try checkPrompt(request.prompt())
}

/// The correction prompt: the turn, its
/// settled cost, its changes in parts
/// split at the roll, and the review's
/// reading.
private func checkPrompt(
  _ prompt: String
) {
  let cost = #"[{"amount":1,"#
    + #""item":"arrow","kind":"use"}]"#
  let read = #"{"amount":2,"#
    + #""item":"gold","kind":"add"}]"#
  for part in [
    "The player: Shoot",
    "Shoot: rolled 3, needed 5",
    "Roll costs (settled): " + cost,
    "Your changes: []",
    "Part 1:\n\n(Shoot: rolled 3, "
      + "needed 5: failure)\n\nPart 2:"
      + "\n\nIt misses. You pocket 2 gold.",
    "The turn as you told it, in 2 parts",
    read,
    "In these words: You pocket 2 gold.",
    "gold ×5",
    "dagger ×1 (sheathed at your hip)",
    "arrow ×5",
  ] {
    XCTAssertTrue(
      prompt.contains(part), part
    )
  }
}
