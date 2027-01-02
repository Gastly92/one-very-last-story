@testable import OneVeryLastStory
import XCTest

/// What was given stays bound to its own
/// gain when a turn's changes are written
/// anew.
@MainActor
final class PaidReviewTests: XCTestCase {
  private let kit = PaidKit()

  /// When the changes are written anew, what
  /// was given stays with its own gain: gone
  /// with it, whatever else of it is gained,
  /// and gone if no one can tell which one
  /// of two alike was left out.
  func testStaysWithItsGain() {
    let gift = Effect.add(
      item: "gold", count: 30
    )
    let other = Effect.add(
      item: "gold", count: 5
    )
    let cases: [([[Effect]], Int)] = [
      ([[gift, other], [other, gift]], 1),
      ([[gift, other], [other]], 0),
      ([[gift, gift], [gift]], 0),
      ([[gift, gift], [gift, gift]], 1),
    ]
    for (sets, count) in cases {
      var turn = Pending(
        id: "t", start: 0, message: "Go"
      )
      turn.stages = [
        Stage(
          action: "pay", effects: sets[0]
        ),
      ]
      turn.paid = [kit.gold(30)]
      let next = turn.restaged([
        Stage(
          action: "fix", effects: sets[1]
        ),
      ])
      XCTAssertEqual(next.paid.count, count)
    }
  }

  /// The narrator sees who gave what as it
  /// corrects the turn, and its correction
  /// says it again, or no one gave it.
  func testCorrects() throws {
    let gains: [Effect] = [
      .add(item: "gold", count: 5),
      .add(item: "gold", count: 30),
    ]
    let listed = ToolEffect.list(
      gains, [kit.gold(30)]
    )
    XCTAssertEqual(
      listed.map(\.from), [nil, "Payer"]
    )
    XCTAssertEqual(
      listed.compactMap(\.payment).count, 1
    )
    let save = try kit.ready()
    var turn = Pending(
      id: "t", start: 0, message: "Go"
    )
    turn.draft = TurnKit().done
    turn.paid = [kit.gold(30)]
    let context = TurnContext(
      save: save,
      pending: turn,
      staged: save,
      telling: Telling()
    )
    for (from, count) in [
      (#", "from": "Payer""#, 1), ("", 0),
    ] {
      let sent = """
        {"effects": [{"kind": "add", \
        "item": "gold", "amount": 30\
        \(from)}]}
        """
      let fix = try ChatGPTModel
        .correction(
          ToolCall(
            name: ChatGPT.correct,
            arguments: Data(sent.utf8)
          ),
          of: context
        )
      XCTAssertEqual(fix.paid?.count, count)
    }
  }

  /// The narrator says who gave it on the
  /// `add`, and the turn keeps that until
  /// it's told.
  func testNamesGiver() async throws {
    let sent = """
      {"action": "pay", "effects": [ \
      {"kind": "add", "item": "gold", \
      "amount": 30, "from": " Payer "}, \
      {"kind": "add", "item": "rope", \
      "amount": 1}, \
      {"kind": "use", "item": "gold", \
      "amount": 1, "from": "Payer"}]}
      """
    let step = try Tools.step(
      for: ToolCall(
        name: "change",
        arguments: Data(sent.utf8)
      ),
      scene: 0
    )
    guard case let .stage(_, _, paid) = step
    else {
      XCTFail("\(step)")
      return
    }
    XCTAssertEqual(
      paid,
      [
        Payment(
          giver: "Payer",
          getter: "",
          item: "gold",
          count: 30
        ),
      ]
    )
    let turn = TurnKit()
    let game = turn.campaign()
    game.keep(try kit.ready())
    try await turn.runner(
      ScriptNarrator([
        step, .finish(turn.done),
      ])
    )
    .play("Go", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.others.map {
        $0.secrets.map(\.stack.count)
      },
      [[30], [9, 1]]
    )
  }

  /// A gift the correction takes back, with
  /// other gold kept: the payer still has
  /// all of theirs.
  func testGiftTakenBack() async throws {
    let gift = Effect.add(
      item: "gold", count: 30
    )
    let other = Effect.add(
      item: "gold", count: 5
    )
    let turn = TurnKit()
    for paid in [[], nil] as [[Payment]?] {
      let game = turn.campaign()
      game.keep(try kit.ready())
      let narrator = ScriptNarrator(
        [
          .stage(
            action: "pay",
            effects: [gift, other],
            paid: [kit.gold(30)]
          ),
          .finish(turn.done),
        ],
        fixes: [
          Correction(
            effects: [other],
            text: ["Done."],
            paid: paid
          ),
        ]
      )
      try await turn.runner(
        narrator,
        reviewer: ScriptReviewer([
          .changes([other], evidence: ""),
          .changes([other], evidence: ""),
        ])
      )
      .play("Go", in: game)
      let save = try XCTUnwrap(game.save)
      XCTAssertEqual(
        save.log.last?.effects, [other]
      )
      XCTAssertEqual(
        save.others[1].secrets
          .map(\.stack.count),
        [9, 30, 1]
      )
    }
  }
}
