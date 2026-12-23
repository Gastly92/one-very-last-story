@testable import OneVeryLastStory
import XCTest

/// ChatGPT's judge, with fake answers: what
/// it's sent and what its answers rule.
@MainActor
final class ChatGPTJudgeTests: XCTestCase {
  private let kit = TurnKit()

  /// A turn where the check felt a sting
  /// the narrator held a bell through.
  private let dispute = Dispute(
    turn: ReviewRequest(
      message: "Go",
      layers: [Layer("Grit", 10)],
      items: Save.start().items,
      rolls: [],
      text: ["You ring the bell."],
      answers: ["The left"]
    ),
    told: [
      .add(item: "bell", count: 1),
      .move(item: "bell", place: "in hand"),
    ],
    read: [.hurt(1)],
    evidence: "It stings."
  )

  /// ChatGPT's ruling: "story" keeps the
  /// narrator's changes and "check" the
  /// review's; any other answer isn't one.
  func testRulings() throws {
    func call(
      _ name: String,
      _ keep: String
    ) -> ToolCall {
      ToolCall(
        name: name,
        arguments: Data(
          #"{"keep": "\#(keep)"}"#.utf8
        )
      )
    }
    XCTAssertEqual(
      try ChatGPTReviewer.ruling(
        call("rule", "story")
      ),
      .narrator
    )
    XCTAssertEqual(
      try ChatGPTReviewer.ruling(
        call("rule", "check")
      ),
      .review
    )
    XCTAssertThrowsError(
      try ChatGPTReviewer.ruling(
        call("rule", "both")
      )
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("rule")
      )
    }
    XCTAssertThrowsError(
      try ChatGPTReviewer.ruling(
        call("report", "story")
      )
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .unknown("report")
      )
    }
  }

  /// ChatGPT's judge gets the turn as told,
  /// the player's answers and both
  /// readings, unstored, with only `rule`.
  func testWhatTheJudgeIsAsked()
    async throws {
    let transport = FakeTransport(
      [.models, .rule("check")]
    )
    let ruling = try await ChatGPTReviewer(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test"
    )
    .judge(dispute)
    XCTAssertEqual(ruling, .review)
    let sent = await transport.replies
      .requests
    let request = try XCTUnwrap(sent.last)
    let body = try request.json()
    XCTAssertEqual(
      body["instructions"] as? String,
      ChatGPT.judgingRules
    )
    XCTAssertEqual(
      body["store"] as? Bool, false
    )
    let spaces = body["tools"]
      as? [[String: Any]]
    let tools = spaces?.first?["tools"]
      as? [[String: Any]]
    XCTAssertEqual(
      tools?.compactMap { $0["name"] }
        as? [String],
      ["rule"]
    )
    let prompt = try request.prompt()
    for shown in [
      "You ring the bell.",
      "The left",
      #""kind":"hurt""#,
      #""place":"in hand""#,
      "It stings.",
    ] {
      XCTAssertTrue(
        prompt.contains(shown), shown
      )
    }
  }

  /// A judge that answers with no ruling
  /// gives no ruling.
  func testNoRuling() async {
    let transport = FakeTransport(
      [.models, .answer([SSE.text("Hmm.")])]
    )
    do {
      _ = try await ChatGPTReviewer(
        access: FakeAccess(),
        transport: transport,
        preferred: "gpt-test"
      )
      .judge(dispute)
      XCTFail("Ruled")
    } catch {
      XCTAssertEqual(
        error as? ReviewError, .noCall
      )
    }
  }

  /// A ruling ChatGPT can't give properly
  /// keeps the narrator's changes.
  func testUnusableRuling() async throws {
    let game = kit.campaign()
    let gold = Reply.answer(
      [
        SSE.function(
          "report",
          #"{"effects": [{"kind": "add", "#
            + #""amount": 1, "#
            + #""item": "gold"}], "#
            + #""evidence": "Gold."}"#
        ),
      ]
    )
    let reviewer = ChatGPTReviewer(
      access: FakeAccess(),
      transport: FakeTransport(
        [.models, gold, gold, .rule("both")]
      ),
      preferred: "gpt-test"
    )
    try await kit.runner(
      ScriptNarrator([.finish(kit.done)]),
      reviewer: reviewer
    )
    .play("Look", in: game)
    XCTAssertEqual(
      game.save?.log.last?.effects, []
    )
    XCTAssertEqual(game.save?.gold, 5)
  }
}
