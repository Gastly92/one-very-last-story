@testable import OneVeryLastStory
import XCTest

/// Rolls for one or several at once: what
/// the app adds to each die, and whose it
/// is.
@MainActor
final class RollTests: XCTestCase {
  private let kit = TurnKit()

  /// The kit's game: the character good
  /// at jumping, Mira better, and Bram
  /// too heavy for it.
  private func party() -> Campaign {
    let game = kit.campaign()
    guard var save = game.save else {
      return game
    }
    save.traits = [gift("Jumping", 2)]
    save.party = [
      Companion(
        name: "Mira",
        items: [],
        traits: [gift("Nimble", 4)]
      ),
      Companion(
        name: "Bram",
        items: [],
        traits: [
          gift("Heavy", -2), gift("Cook"),
        ]
      ),
    ]
    game.keep(save)
    return game
  }

  private func gift(
    _ name: String,
    _ bonus: Int? = nil
  ) -> Trait {
    Trait(
      name: name,
      kind: .skill,
      note: "",
      bonus: bonus
    )
  }

  /// Four jump a gap: a die each, with
  /// their own strength found in any case,
  /// so some land and some don't. A
  /// stranger has no sheet to lean on.
  func testSeveralAtOnce() async throws {
    let game = party()
    let die = FakeDie([10, 9, 13, 11])
    let narrator = ScriptNarrator([
      leap([
        jump(nil, "jumping"),
        jump("mira", " NIMBLE "),
        jump("Bram", "Heavy"),
        jump("The guard"),
      ]),
      .finish(kit.done),
    ])
    try await kit.runner(narrator, die)
      .play("We all jump", in: game)
    let save = try XCTUnwrap(game.save)
    let rolls = try XCTUnwrap(
      save.log.last?.rolls
    )
    XCTAssertEqual(die.rolls, 4)
    XCTAssertEqual(
      rolls.map(\.passed),
      [true, true, false, false]
    )
    XCTAssertEqual(
      rolls.map(\.summary),
      [
        "Jump: rolled 10 + 2 (Jumping) = "
          + "12, needed 12: success",
        "Mira · Jump: rolled 9 + 4 "
          + "(Nimble) = 13, needed 12: "
          + "success",
        "Bram · Jump: rolled 13 − 2 "
          + "(Heavy) = 11, needed 12: "
          + "failure",
        "The guard · Jump: rolled 11, "
          + "needed 12: failure",
      ]
    )
    XCTAssertEqual(
      save.rolls.map(\.roll.who),
      ["The guard", "Bram", "Mira", nil]
    )
    XCTAssertEqual(
      save.rolls[2].title,
      "Turn 1: Mira · Jump"
    )
  }

  /// Two rolls never share a journal row,
  /// even when an action is named like
  /// another with who tried it, and the
  /// rows are the same once loaded again.
  func testRowsStayApart() async throws {
    let game = party()
    let narrator = ScriptNarrator([
      leap([jump("Mira")]),
      leap([jump()], action: "leap-Mira"),
      .finish(kit.done),
    ])
    try await kit.runner(
      narrator, FakeDie([9, 7])
    )
    .play("We jump", in: game)
    let save = try XCTUnwrap(game.save)
    let ids = save.rolls.map(\.id)
    XCTAssertEqual(ids.count, 2)
    XCTAssertEqual(Set(ids).count, 2)
    let loaded = try JSONDecoder().decode(
      Save.self,
      from: JSONEncoder().encode(save)
    )
    XCTAssertEqual(
      loaded.rolls.map(\.id), ids
    )
  }

  /// How the player played moves every die
  /// of the turn: the first view given
  /// holds, whatever a later roll says. A
  /// skill with no number adds nothing.
  func testPlayHolds() async throws {
    let game = party()
    let narrator = ScriptNarrator([
      leap([jump("Bram", "Cook")], play: 3),
      leap(
        [jump(nil, "Jumping")],
        action: "climb",
        play: -5
      ),
      .finish(kit.done),
    ])
    try await kit.runner(
      narrator, FakeDie([9, 7])
    )
    .play("Swing on the rope", in: game)
    let rolls = game.save?.log.last?.rolls
    XCTAssertEqual(
      rolls?.map(\.sum),
      [
        "9 + 3 (your play) = 12",
        "7 + 2 (Jumping) + 3 (your play) "
          + "= 12",
      ]
    )
    XCTAssertEqual(
      rolls?.map(\.passed), [true, true]
    )
  }

  /// A plain first roll holds too.
  func testPlainPlayHolds() async throws {
    let game = party()
    let narrator = ScriptNarrator([
      leap([jump()]),
      leap(
        [jump()], action: "climb", play: 5
      ),
      .finish(kit.done),
    ])
    try await kit.runner(
      narrator, FakeDie([9, 7])
    )
    .play("I jump", in: game)
    XCTAssertEqual(
      game.save?.log.last?.rolls
        .map(\.sum),
      ["9", "7"]
    )
  }

  /// A strength that isn't on that
  /// person's sheet is refused before any
  /// die is rolled or cost paid, and the
  /// narrator told whose.
  func testUnknownStrength() async throws {
    let game = party()
    let die = FakeDie([20])
    let arrow = ShootNarrator.arrow
    let narrator = ScriptNarrator([
      .roll(
        Request(
          action: "a",
          target: 9,
          tries: [
            jump(), jump("Mira", "Jumping"),
          ],
          cost: [arrow]
        )
      ),
      .roll(
        Request(
          action: "b",
          label: "Jump",
          target: 9,
          strength: "Nimble"
        )
      ),
      .finish(kit.done),
    ])
    try await kit.runner(
      narrator, die, patience: 3
    )
    .play("Jump", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(die.rolls, 0)
    XCTAssertEqual(kit.arrows(game), 5)
    XCTAssertEqual(save.log.last?.rolls, [])
  }

  /// The narrator is told whose sheet
  /// lacks it.
  func testUnknownNote() throws {
    let save = try XCTUnwrap(party().save)
    XCTAssertThrowsError(
      try save.backing(jump("Mira", "Fly"))
    ) {
      let refused = $0 as? Refused
      XCTAssertEqual(
        refused?.cause as? LedgerError,
        .missing("Fly")
      )
      XCTAssertEqual(
        refused?.note.hasPrefix(
          "`roll`: Mira has no skill Fly"
        ),
        true
      )
    }
    XCTAssertThrowsError(
      try save.backing(jump(nil, "Fly"))
    ) {
      let refused = $0 as? Refused
      XCTAssertEqual(
        refused?.note.hasPrefix(
          "`roll`: the character has no"
        ),
        true
      )
    }
  }

  /// Every tool's schema is JSON, with the
  /// roll's own among the narrator's.
  func testSchema() throws {
    let game = party()
    let save = try XCTUnwrap(game.save)
    let context = TurnContext(
      save: save,
      pending: Pending(
        id: "t", start: 0, message: "Jump"
      ),
      staged: save,
      telling: Telling()
    )
    let tools = try ChatGPT.offered(context)
      as? [[String: Any]]
    XCTAssertEqual(
      tools?.map { $0["name"] as? String },
      [
        "roll", "search", "travel",
        "game", "change", "finish",
      ]
    )
    XCTAssertTrue(
      ChatGPT.prompt(context).contains(
        """
        Companions' skills: Mira, Nimble \
        (skill, +4): ; Bram, Heavy \
        (skill, −2): ; Bram, Cook (skill):
        """
      )
    )
  }
}
