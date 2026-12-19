@testable import OneVeryLastStory
import XCTest

/// A turn the narrator's correction didn't
/// settle goes to the judge, so it never
/// waits on the player: which reading it
/// keeps, when the narrator's stands
/// anyway, and what ChatGPT's judge asks.
@MainActor
final class JudgeTests: XCTestCase {
  private let kit = TurnKit()
  private let bell = "bell"
  private let save = Save.start()

  /// A shot costing an arrow, then a bell
  /// taken up and held.
  private var shot: Pending {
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
        action: "take",
        effects: [.add(item: bell, count: 1)]
      ),
      Stage(
        action: "hold",
        effects: [
          .move(
            item: bell, place: "in hand"
          ),
        ]
      ),
    ]
    return pending
  }

  /// What a dispute about `shot` shows.
  private var dispute: Dispute {
    Dispute(
      turn: ReviewRequest(
        message: "Go",
        health: 10,
        items: save.items,
        rolls: [],
        text: ["You ring the bell."],
        answers: ["The left"]
      ),
      told: shot.effects,
      read: [.hurt(1)],
      evidence: "It stings."
    )
  }

  /// The sample's reviewer keeps the
  /// narrator's changes.
  func testSampleKeepsTheStory() {
    XCTAssertEqual(
      SampleReviewer().judge(dispute),
      .narrator
    )
  }

  /// The review's reading replaces the
  /// narrator's changes, its costs kept,
  /// and the narrator's moves follow it
  /// where the ledger takes them.
  func testStagingTheReview() {
    var stocked = save
    stocked.items.append(
      Stack(item: "arrow", count: 1)
    )
    let arrow = ShootNarrator.arrow
    let take = Effect.add(
      item: bell, count: 1
    )
    let kept = TurnRunner.staging(
      [arrow, take], of: shot, stocked
    )
    XCTAssertEqual(
      kept?.effects, shot.effects
    )
    // No bell: holding it is dropped.
    let none = TurnRunner.staging(
      [arrow], of: shot, stocked
    )
    XCTAssertEqual(none?.effects, [arrow])
  }

  /// The narrator's changes stand when the
  /// review's reading lacks a roll's cost,
  /// can't be placed around the costs, or
  /// the ledger refuses it.
  func testUnusableReadings() {
    var stocked = save
    stocked.items.append(
      Stack(item: "arrow", count: 1)
    )
    let arrow = ShootNarrator.arrow
    XCTAssertNil(
      TurnRunner.staging(
        [.hurt(1)], of: shot, stocked
      )
    )
    let rope = Effect.use(
      item: "rope", count: 1
    )
    XCTAssertNil(
      TurnRunner.staging(
        [arrow, rope], of: shot, stocked
      )
    )
    var split = shot
    split.stages.insert(
      Stage(
        action: "rest", effects: [.heal(1)]
      ),
      at: 0
    )
    XCTAssertNil(
      TurnRunner.staging(
        [arrow, .heal(2)], of: split, stocked
      )
    )
  }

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
