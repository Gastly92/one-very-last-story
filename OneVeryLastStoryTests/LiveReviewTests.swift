@testable import OneVeryLastStory
import XCTest

/// The reviewer on ChatGPT, with fake
/// answers: what it asks, what it reads
/// back, and live turns it settles.
@MainActor
final class LiveReviewTests: XCTestCase {
  private let kit = TurnKit()

  /// A turn: an arrow shot that missed.
  private let turn = ReviewRequest(
    message: "Shoot the guard",
    layers: [Layer("Grit", 10)],
    items: [
      Stack(.gold, count: 5),
      Stack(
        item: "arrow",
        count: 5,
        place: "in the quiver"
      ),
    ],
    rolls: [
      Roll(
        action: "shoot",
        label: "Shoot",
        target: 5,
        result: 3
      ),
    ],
    text: ["You loose an arrow. It misses."],
    answers: ["The left pouch"]
  )

  /// A report of `effects` (JSON).
  private func report(
    _ effects: String = "[]"
  ) -> Reply {
    .answer(
      [
        SSE.text("Checking."),
        SSE.function(
          "report",
          #"{"effects": \#(effects), "#
            + #""evidence": "It misses."}"#
        ),
      ]
    )
  }

  /// One arrow used.
  private let arrow = #"[{"kind": "use", "#
    + #""amount": 1, "item": "arrow"}]"#

  private func reviewer(
    _ transport: FakeTransport
  ) -> ChatGPTReviewer {
    ChatGPTReviewer(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test"
    )
  }

  /// A report of the arrow.
  func testReports() async throws {
    let transport = FakeTransport(
      [.models, report(arrow)]
    )
    let review = try await reviewer(
      transport
    )
    .review(turn)
    XCTAssertEqual(
      review,
      .changes(
        [.use(item: "arrow", count: 1)],
        evidence: "It misses."
      )
    )
    let sent = await transport.replies
      .requests
    try check(XCTUnwrap(sent.last))
  }

  /// No change, and a question.
  func testNothingAndAsking() async throws {
    let transport = FakeTransport(
      [
        .models,
        report(),
        .answer(
          [
            SSE.function(
              "ask",
              #"{"question": "Which?"}"#
            ),
          ]
        ),
      ]
    )
    let checker = reviewer(transport)
    let none = try await checker.review(turn)
    XCTAssertEqual(
      none,
      .changes([], evidence: "It misses.")
    )
    let asked = try await checker.review(
      turn
    )
    XCTAssertEqual(asked, .unclear("Which?"))
  }

  /// Once it has asked all it may, the
  /// reviewer is offered only `report`, and
  /// told so.
  func testOutOfQuestions() async throws {
    let transport = FakeTransport(
      [.models, report()]
    )
    let answered = ReviewRequest(
      message: turn.message,
      layers: turn.layers,
      items: turn.items,
      rolls: turn.rolls,
      text: turn.text,
      answers: ["Left", "Right"]
    )
    XCTAssertFalse(answered.canAsk)
    _ = try await reviewer(transport)
      .review(answered)
    let sent = await transport.replies
      .requests
    let request = try XCTUnwrap(sent.last)
    let tools = try request.json()["tools"]
      as? [[String: Any]]
    let functions = tools?.first?["tools"]
      as? [[String: Any]]
    XCTAssertEqual(
      functions?.compactMap {
        $0["name"] as? String
      },
      ["report"]
    )
    XCTAssertTrue(
      try request.prompt().contains(
        "You've asked all you may"
      )
    )
  }

  /// Answers that give no review.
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
      Reply(lines: [SSE.text("Cut")]),
      as: ChatGPTError.cutOff
    )
    await refuse(
      .answer([SSE.function("roll", "{}")]),
      as: ToolError.unknown("roll")
    )
    await refuse(
      .answer(
        [SSE.function("report", "{}")]
      ),
      as: ToolError.invalid("report")
    )
    await refuse(
      report(
        #"[{"kind": "fly", "amount": 1}]"#
      ),
      as: ToolError.invalid("fly")
    )
  }

  /// Reviews with `answer`, expecting
  /// `expected`.
  private func refuse<Expected>(
    _ answer: Reply,
    as expected: Expected,
    line: UInt = #line
  ) async where Expected: Error & Equatable {
    let transport = FakeTransport(
      [.models, answer]
    )
    do {
      _ = try await reviewer(transport)
        .review(turn)
      XCTFail("no error", line: line)
    } catch {
      // An answer that can't be used
      // comes wrapped, with its note.
      let refused = error as? Refused
      let cause = refused?.cause ?? error
      XCTAssertEqual(
        cause as? Expected,
        expected,
        line: line
      )
    }
  }

  /// A live turn on ChatGPT that spends an
  /// arrow is saved once ChatGPT's review
  /// reads the same. One it reads as
  /// changing nothing, even corrected, goes
  /// to ChatGPT's judge: keeping the check's
  /// reading would drop the arrow the shot
  /// cost, so the story's stands.
  func testLiveTurns() async throws {
    let game = kit.campaign()
    try await kit.runner(
      narrator(),
      FakeDie([3]),
      reviewer: reviewer(
        FakeTransport(
          [.models, report(arrow)]
        )
      )
    )
    .play("Shoot", in: game)
    XCTAssertNil(game.save?.pending)
    XCTAssertEqual(game.save?.log.count, 1)
    XCTAssertEqual(kit.arrows(game), 4)
    let other = kit.campaign()
    let judged = FakeTransport(
      [
        .models, report(), report(),
        .rule("check"),
      ]
    )
    try await kit.runner(
      narrator(fix: #"{"effects": []}"#),
      FakeDie([3]),
      reviewer: reviewer(judged)
    )
    .play("Shoot", in: other)
    XCTAssertEqual(other.save?.log.count, 1)
    XCTAssertEqual(kit.arrows(other), 4)
  }

  /// A ChatGPT narrator that shoots, then
  /// tells the miss, and corrects the turn
  /// with `fix` (`correct`'s arguments).
  private func narrator(
    fix: String? = nil
  ) -> ModelNarrator {
    let correction = fix.map {
      Reply.answer(
        [SSE.function("correct", $0)]
      )
    }
    return kit.chatGPT(
      FakeTransport(
        [
          .models,
          .answer([SSE.call(kit.shot)]),
          .answer(
            [
              SSE.text("It misses."),
              SSE.call(.finish(kit.done)),
            ]
          ),
        ] + [correction].compactMap(\.self)
      )
    )
  }
}

/// The review request: streamed,
/// unstored, with the reviewer's tools
/// and the turn.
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
    ChatGPT.reviewing
  )
  let tools = body["tools"]
    as? [[String: Any]]
  let story = try XCTUnwrap(tools?.first)
  XCTAssertEqual(
    story["name"] as? String,
    ChatGPT.namespace
  )
  let functions = story["tools"]
    as? [[String: Any]]
  XCTAssertEqual(
    functions?.compactMap {
      $0["name"] as? String
    },
    ["report", "ask"]
  )
  let prompt = try request.prompt()
  for part in [
    "Shoot the guard", "arrow ×5",
    "It misses.", "The left pouch",
    "gold ×5, arrow ×5 (in the quiver)",
    "layers Grit 10 of 10",
  ] {
    XCTAssertTrue(
      prompt.contains(part), part
    )
  }
}
