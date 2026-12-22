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
  /// rolled; asked again past the turn's
  /// patience, the turn stops with why,
  /// keeping what it noted.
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
        error as? LedgerError,
        .missing("arrow")
      )
    }
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(
      game.save?.pending?.refused,
      [
        "the cost of `roll` (arrow −1): "
          + "the sheet has no arrow, or "
          + "not that much",
      ]
    )
  }

  /// A call the tools don't take is noted
  /// with the words written before it, and
  /// the model's next answer goes on.
  func testCorrectsACall() async throws {
    let game = kit.campaign()
    let cues: [Cue] = [
      .text("You reach out."),
      .raw("teleport", "{}"),
      .raw("roll", "{}"),
      .text("Done."),
      .call(.finish(kit.done)),
    ]
    let runner = kit.runner(
      ModelNarrator(
        model: ScriptModel(cues)
      ),
      patience: 2
    )
    try await runner.play("Go", in: game)
    XCTAssertEqual(
      game.save?.log.last?.text,
      ["You reach out.", "Done."]
    )
  }

  func testNotes() {
    let notes = [
      Refused(ToolError.unknown("fly")),
      Refused(ToolError.invalid("roll")),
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
        "`change` (Health −0, Health +2): "
          + "an amount must be 1 or more",
        "`change` (): the sheet has no "
          + "room for Ana",
      ]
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
