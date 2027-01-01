@testable import OneVeryLastStory
import XCTest

/// Games as ChatGPT asks for them and is
/// told of them, and the sample's.
@MainActor
final class ChatGPTGamesTests: XCTestCase {
  private let kit = GameKit()

  private func bid(
    _ json: String
  ) throws -> Bid? {
    let step = try Tools.step(
      for: ToolCall(
        name: "game",
        arguments: Data(json.utf8)
      ),
      scene: 0
    )
    guard case .game(let bid) = step else {
      return nil
    }
    return bid
  }

  /// A call as the model writes it, with
  /// blanks for what it doesn't use.
  func testCall() throws {
    let asked = try bid("""
      {"action": "r", "what": "set",
      "game": " Riddles ",
      "with": ["Hobb", " "], "stakes": [
      {"who": "", "item": "gold",
      "amount": 2, "favor": ""},
      {"item": "ring"},
      {"who": "Hobb ", "item": "",
      "amount": 0, "favor": "a meal"},
      {"who": "Hobb"}],
      "answer": "an echo", "winner": ""}
      """)
    guard case .set(let table) = asked?.move
    else {
      XCTFail("Not set")
      return
    }
    XCTAssertEqual(table.game, "Riddles")
    XCTAssertEqual(table.others, ["Hobb"])
    XCTAssertEqual(
      table.stakes,
      [
        Stake(what: "gold", count: 2),
        Stake(what: "ring", count: 1),
        Stake(who: "Hobb", what: "a meal"),
      ]
    )
    XCTAssertEqual(table.answer, "an echo")
    XCTAssertFalse(table.isAgreed)
    XCTAssertFalse(table.isChance)
  }

  /// Each call reads back as it was, but
  /// lots have no answer.
  func testRoundTrip() throws {
    for move in [
      .set(GameKit.riddle),
      .set(GameKit.lots),
      .settle(.hero), .settle(.nobody),
      .settle(.other("Hobb")),
      .settle(nil), .stop,
    ] as [Bid.Move] {
      let made = Bid(action: "a", move: move)
      let call = Tools.call(for: .game(made))
      XCTAssertEqual(
        try Tools.step(for: call, scene: 0),
        .game(made)
      )
    }
    let lots = try bid("""
      {"action": "a", "what": "set",
      "game": "Lots", "with": ["Hobb"],
      "chance": true, "agreed": true,
      "answer": "7"}
      """)
    guard case .set(let table) = lots?.move
    else {
      XCTFail("Not set")
      return
    }
    XCTAssertNil(table.answer)
  }

  /// What doesn't fit is refused, and the
  /// note never shows the answer.
  func testInvalid() {
    for fields in [
      #""game": "", "with": ["Hobb"]"#,
      #""game": "Lots", "with": [" "]"#,
      #""game": "Lots""#,
      """
      "game": "Lots", "with": ["Hobb"],
      "stakes": [{"item": "gold",
      "amount": -1}]
      """,
    ] {
      let json = """
        {"action": "a", "what": "set",
        "answer": "echo", \(fields)}
        """
      XCTAssertThrowsError(
        try bid(json), fields
      ) {
        XCTAssertEqual(
          $0 as? ToolError,
          .invalid("game")
        )
      }
      let call = ToolCall(
        name: "game",
        arguments: Data(json.utf8)
      )
      XCTAssertEqual(
        Refused(.invalid("game"), call: call)
          .note,
        "`game`: its arguments don't fit"
      )
    }
  }

  func testPrompt() throws {
    var save = try kit.save()
    XCTAssertEqual(
      ChatGPT.games(save), "Game: none"
    )
    save.games.table = GameKit.riddle
    XCTAssertEqual(
      ChatGPT.games(save),
      """
      Game: Riddles, with Hobb. Put in: \
      Hobb: a hot meal; the character: \
      \(GameKit.gold) ×1. The answer, which \
      the player doesn't know: an echo. Set \
      this turn: the player hasn't \
      answered, so end the turn first.
      """
    )
    save.revision += 1
    XCTAssertFalse(
      ChatGPT.games(save)
        .contains("Set this turn")
    )
    save.games.table = GameKit.lots
    save.games.table?.stakes = []
    save.games.table?.since = save.revision
    XCTAssertEqual(
      ChatGPT.games(save),
      """
      Game: Lots, with hobb. For nothing \
      but the evening. The app draws.
      """
    )
    let context = TurnContext(
      save: save,
      pending: Pending(
        id: "t", start: 0, message: "Go"
      ),
      staged: save,
      telling: Telling()
    )
    XCTAssertTrue(
      ChatGPT.prompt(context)
        .contains("Game: Lots, with hobb.")
    )
  }

  /// A correction sees what changed hands as
  /// settled, and nothing of the answer.
  func testCorrection() throws {
    let save = try kit.save()
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(
        action: "a",
        effects: [
          .game(.set(GameKit.riddle)),
          .add(item: "pearl", count: 1),
        ],
        isCost: true
      ),
    ]
    let text = try ChatGPT.mismatch(
      TurnContext(
        save: save,
        pending: pending,
        staged: save,
        telling: Telling()
      ),
      reviewed: [],
      evidence: ""
    )
    XCTAssertTrue(text.contains("pearl"))
    XCTAssertFalse(text.contains("echo"))
  }

  /// The sample's straws: a coin each way,
  /// read the same by its review.
  func testSample() async throws {
    let who = "The stranger"
    for (die, mine) in [
      ([9, 1], 6), ([1, 9], 4), ([], nil),
    ] as [([Int], Int?)] {
      let harm = kit.place.fight.harm
      var save = SeedData.played()
      let coins = mine == nil ? 0 : 5
      save.items = coins == 0
        ? [] : [Stack(.gold, count: coins)]
      let game = harm.campaign(save)
      let fake = FakeDie(die)
      try await TurnRunner(
        narrator: ModelNarrator.sample(
          pace: .zero
        ),
        reviewer: SampleReviewer(),
        store: harm.kit.store,
        cast: fake.cast,
        now: TurnKit.still,
        roll: fake.roll
      ) { "turn" }
      .play("Play short straw", in: game)
      let next = try XCTUnwrap(game.save)
      XCTAssertEqual(
        GameKit.count(next), mine
      )
      XCTAssertEqual(
        next.scene, mine == nil ? 1 : 2
      )
      XCTAssertEqual(
        next.log.last?.mark?.outcome,
        .agreed
      )
      guard let mine else {
        continue
      }
      XCTAssertEqual(
        next.holding(
          GameKit.gold, of: who
        )?.count ?? 0,
        6 - mine
      )
    }
  }
}
