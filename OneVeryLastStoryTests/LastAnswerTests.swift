@testable import OneVeryLastStory
import XCTest

/// Calls a tool the app lacks until its
/// answer is its last.
private struct Flier: Narrator {
  func next(
    _ context: TurnContext
  ) throws -> Step {
    guard context.last else {
      throw ToolError.unknown("fly")
    }
    return .finish(
      Ending(
        text: ["You stay."],
        suggestions: ["Go"],
        scene: 0
      )
    )
  }
}

/// Calls a tool the app lacks, then asks
/// for a roll, counting its answers.
private actor Pushy: Narrator {
  private(set) var answers = 0

  func next(
    _: TurnContext
  ) throws -> Step {
    answers += 1
    guard answers > 1 else {
      throw ToolError.unknown("fly")
    }
    return .roll(
      Request(
        action: "push",
        label: "Push on",
        target: 10,
        cost: [.spendGold(1)]
      )
    )
  }
}

/// A clock a second later each reading.
@MainActor
private final class Ticks {
  private let start = Moment.now
  private var ticks = 0

  func now() -> Moment {
    ticks += 1
    return start.advanced(
      by: .seconds(ticks)
    )
  }
}

/// What a refused call is noted with, and
/// the narrator's last answer once a
/// turn's patience is spent.
@MainActor
final class LastAnswerTests: XCTestCase {
  private let kit = TurnKit()

  /// A call's arguments are quoted only
  /// so far.
  func testQuotesSomeArguments() {
    let long = String(
      repeating: "a", count: 400
    )
    let refused = Refused(
      .invalid("roll"),
      call: ToolCall(
        name: "roll",
        arguments: Data(long.utf8)
      )
    )
    XCTAssertEqual(
      refused.note,
      "`roll`: its arguments don't fit: "
        + String(repeating: "a", count: 300)
    )
    XCTAssertEqual(
      refused.cause as? ToolError,
      .invalid("roll")
    )
  }

  /// A call the tools don't take is noted
  /// with what it sent; with its patience
  /// spent, the narrator's next answer is
  /// its last, and ends the turn.
  func testLastAnswer() async throws {
    let game = kit.campaign()
    let fly = Cue.raw(
      "change",
      #"{"action":"a","effects":"#
        + #"[{"kind":"fly"}]}"#
    )
    let model = ScriptModel(
      [fly, .call(.finish(kit.done))]
    )
    try await kit.runner(
      ModelNarrator(model: model),
      patience: 1
    )
    .play("Fly", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(
      save.log.last?.mark?.notes,
      [
        "`change`: its `fly` doesn't fit: "
          + #"{"action":"a","effects":"#
          + #"[{"kind":"fly"}]}"#,
      ]
    )
  }

  /// Out of patience, the narrator is
  /// told its answer is the last.
  func testTellsTheLast() async throws {
    let game = kit.campaign()
    try await kit
      .runner(Flier(), patience: 2)
      .play("Fly", in: game)
    let entry = game.save?.log.last
    XCTAssertEqual(
      entry?.text, ["You stay."]
    )
    XCTAssertEqual(entry?.mark?.refused, 2)
  }

  /// A valid roll in the last answer
  /// isn't taken: nothing is rolled or
  /// staged, the turn stops with why
  /// noted, and the narrator isn't asked
  /// again.
  func testLastCanOnlyFinish() async {
    let game = kit.campaign()
    let pushy = Pushy()
    let die = FakeDie([20])
    do {
      try await kit
        .runner(pushy, die, patience: 1)
        .play("Push", in: game)
      XCTFail("Rolled in its last answer")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .overstepped
      )
    }
    let turn = game.save?.pending
    XCTAssertEqual(turn?.rolls, [])
    XCTAssertEqual(turn?.stages, [])
    XCTAssertEqual(
      turn?.refused,
      [
        "`fly`: there's no such tool",
        "`roll`: this answer can only "
          + "call `finish`",
      ]
    )
    XCTAssertEqual(die.rolls, 0)
    XCTAssertEqual(game.save?.gold, 5)
    let answers = await pushy.answers
    XCTAssertEqual(answers, 2)
  }

  /// A last answer the tools can't read
  /// is noted with what it sent and its
  /// wait before the turn stops, and is
  /// still there when the turn is
  /// finished later.
  func testKeepsTheLastRefusal()
    async throws {
    let game = kit.campaign()
    let bad = ScriptModel(
      [
        .raw("change", #"{"first":1}"#),
        .raw("finish", #"{"second":2}"#),
      ]
    )
    do {
      try await ticking(bad)
        .play("Go", in: game)
      XCTFail("Finished unread")
    } catch {
      XCTAssertEqual(
        error as? ToolError,
        .invalid("finish")
      )
    }
    let notes = [
      "`change`: its arguments don't fit: "
        + #"{"first":1}"#,
      "`finish`: its arguments don't fit: "
        + #"{"second":2}"#,
    ]
    let turn = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertEqual(turn.refused, notes)
    XCTAssertEqual(turn.waited.telling, 2)
    XCTAssertEqual(
      game.save?.turnRows.first?.notes,
      notes.map { "Refused: " + $0 }
    )
    let good = ScriptModel(
      [.call(.finish(kit.done))]
    )
    try await ticking(good).resume(game)
    let mark = game.save?.log.last?.mark
    XCTAssertEqual(mark?.notes, notes)
    XCTAssertEqual(mark?.refused, 2)
  }

  /// A runner on `model` with a ticking
  /// clock and patience for one refusal.
  private func ticking(
    _ model: ScriptModel
  ) -> TurnRunner {
    TurnRunner(
      narrator: ModelNarrator(model: model),
      reviewer: Agreeing(kit.watch),
      store: kit.store,
      patience: 1,
      now: Ticks().now,
      roll: FakeDie([]).roll
    ) { "turn" }
  }

  /// The last answer is offered only
  /// `finish`, and told to end the turn.
  func testLastRequest() throws {
    let save = Save.start()
    var context = TurnContext(
      save: save,
      pending: Pending(
        id: "t", start: 0, message: "Go"
      ),
      staged: save,
      telling: Telling()
    )
    XCTAssertEqual(
      try names(context),
      [
        "roll", "search", "travel",
        "game", "change", "finish",
      ]
    )
    XCTAssertEqual(
      ChatGPT.asked(context),
      ChatGPT.prompt(context)
    )
    context.last = true
    XCTAssertEqual(
      try names(context), ["finish"]
    )
    XCTAssertTrue(
      ChatGPT.asked(context).hasSuffix(
        "\n\n" + ChatGPT.lastAnswer
      )
    )
  }

  /// The tools a request in `context`
  /// offers.
  private func names(
    _ context: TurnContext
  ) throws -> [String] {
    let request = try ChatGPT.answer(
      context, model: "m", token: "t"
    )
    let spaces = try request.json()["tools"]
      as? [[String: Any]]
    let tools = spaces?.first?["tools"]
      as? [[String: Any]]
    return (tools ?? []).compactMap {
      $0["name"] as? String
    }
  }
}
