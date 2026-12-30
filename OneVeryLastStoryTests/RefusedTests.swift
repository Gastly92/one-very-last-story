@testable import OneVeryLastStory
import XCTest

/// Buys for 9 gold; told that was
/// refused, for 3.
private struct Haggler: Narrator {
  static let high = "`change` (Gold −9): "
    + "the sheet has no gold, or not that "
    + "much"

  func next(_ context: TurnContext) -> Step {
    let turn = context.pending
    guard !turn.isStaged("buy") else {
      return .finish(
        Ending(
          text: ["Sold."],
          suggestions: ["Go"],
          scene: 0
        )
      )
    }
    let price = turn.refused == [Self.high]
      ? 3 : 9
    return .stage(
      action: "buy",
      effects: [.spendGold(price)]
    )
  }
}

/// Steps the app refuses are told to the
/// narrator, which goes on from there.
@MainActor
final class RefusedTests: XCTestCase {
  private let kit = TurnKit()

  /// The narrator hears why its change was
  /// refused and asks for one that fits.
  func testCorrectsAChange() async throws {
    let game = kit.campaign()
    try await kit
      .runner(Haggler(), patience: 3)
      .play("Buy the map", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(save.gold, 2)
    XCTAssertNil(save.pending)
    XCTAssertEqual(
      save.log.last?.effects,
      [.spendGold(3)]
    )
  }

  /// A roll whose cost is refused isn't
  /// rolled; asked for again in the last
  /// answer, which can only end the turn,
  /// the turn stops with why, keeping
  /// both refusals.
  func testOutOfPatience() async {
    let game = Campaign.sample(at: .now)
    let die = FakeDie([15])
    let runner = kit.runner(
      ShootNarrator(), die, patience: 1
    )
    do {
      try await runner
        .play("Sneak and shoot", in: game)
      XCTFail("Shot with no arrow")
    } catch {
      XCTAssertEqual(
        error as? TurnError, .overstepped
      )
    }
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(
      game.save?.pending?.refused,
      [
        "the cost of `roll` (arrow −1): "
          + "the sheet has no arrow, or "
          + "not that much",
        "`roll`: this answer can only "
          + "call `finish`",
      ]
    )
  }

  /// Words written with a refused step
  /// tell what didn't happen: they're
  /// dropped, earlier ones kept, and the
  /// turn, cut short and resumed, ends as
  /// the narrator corrects it.
  func testDropsRefusedWords()
    async throws {
    let game = kit.campaign()
    let loot = Step.stage(
      action: "loot", effects: [.gainGold(1)]
    )
    let first = kit.model(
      [
        .text("You draw."),
        .call(loot),
        .text("You vanish."),
        .raw("teleport", "{}"),
        .text("You fly."),
        .call(
          .stage(
            action: "fly",
            effects: [.spendGold(9)]
          )
        ),
        .fail,
      ],
      patience: 2
    )
    do {
      try await first.play("Go", in: game)
      XCTFail("The model was down")
    } catch {
      XCTAssertTrue(error is ModelDown)
    }
    let turn = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertEqual(turn.told, ["You draw."])
    XCTAssertEqual(turn.refused.count, 2)
    let second = kit.model(
      [
        .text("You stay put."),
        .call(.finish(kit.done)),
      ],
      patience: 2
    )
    try await second.resume(game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.log.last?.text,
      ["You draw.", "You stay put."]
    )
    XCTAssertEqual(save.gold, 6)
  }

  func testNotes() {
    let notes = [
      Refused(ToolError.unknown("fly")),
      Refused(ToolError.invalid("roll")),
      Refused(
        .unknown("fly"), call: call("fly")
      ),
      Refused(
        .invalid("roll"), call: call("roll")
      ),
      Refused(
        .invalid("hurt"),
        call: call("change")
      ),
      Refused(
        .notPositive,
        call: "`change`",
        effects: [.hurt(0), .heal(2)]
      ),
      Refused(
        .tooMany("Ana"),
        call: "`change`",
        effects: []
      ),
    ]
    .map(\.note)
    XCTAssertEqual(
      notes,
      [
        "`fly`: there's no such tool",
        "`roll`: its arguments don't fit",
        "`fly`: there's no such tool",
        "`roll`: its arguments don't fit: "
          + #"{"a":1}"#,
        "`change`: harm isn't a change: end "
          + "the turn on a `blow`, or "
          + "`afflict` what lasts",
        "`change` (Harm 0, Mended 2): "
          + "an amount must be 1 or more",
        "`change` (): the sheet has no "
          + "room for Ana",
      ]
    )
  }

  /// A call to `name`.
  private func call(
    _ name: String
  ) -> ToolCall {
    ToolCall(
      name: name,
      arguments: Data(#"{"a":1}"#.utf8)
    )
  }

  /// The narrator's request lists them.
  func testPrompt() throws {
    let save = Save.start()
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.refused = ["one", "two"]
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: pending,
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains("Refused: one; two\n")
    )
    // A turn saved before 0.5.19 has none.
    let old = try JSONDecoder().decode(
      Pending.self,
      from: Data(
        """
        {"id":"t","start":0,"message":"Go",\
        "rolls":[],"stages":[]}
        """.utf8
      )
    )
    XCTAssertEqual(old.refused, [])
  }
}

private extension TurnKit {
  /// A runner whose model answers `cues`.
  @MainActor
  func model(
    _ cues: [Cue],
    patience: Int
  ) -> TurnRunner {
    runner(
      ModelNarrator(
        model: ScriptModel(cues)
      ),
      patience: patience
    )
  }
}
