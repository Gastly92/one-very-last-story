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
      ["roll", "change", "finish"]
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
