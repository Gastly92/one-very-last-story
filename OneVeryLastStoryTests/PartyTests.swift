@testable import OneVeryLastStory
import XCTest

/// Companions and what they carry: the
/// ledger's rules for them, the tools'
/// changes, receipts, and what the
/// narrator and the review are told.
@MainActor
final class PartyTests: XCTestCase {
  private let kit = TurnKit()
  private let rope = Trade.add(
    item: "rope", count: 2
  )

  /// A companion joins once, whatever the
  /// name's case; their things are
  /// used and moved like the character's;
  /// leaving takes it all.
  func testLedger() throws {
    var save = try Save.start().applying(
      [
        .join("Bram"),
        .join("bram"),
        .ally("BRAM", rope),
        .join("Mara"),
        .ally("Mara", rope),
        .ally(
          "Bram",
          .use(item: "rope", count: 1)
        ),
        .ally(
          "Bram",
          .move(
            item: "rope", place: "coiled"
          )
        ),
      ]
    )
    XCTAssertEqual(
      save.party,
      [
        Companion(
          name: "Bram",
          items: [
            Stack(
              item: "rope",
              count: 1,
              place: "coiled"
            ),
          ]
        ),
        Companion(
          name: "Mara",
          items: [
            Stack(item: "rope", count: 2),
          ]
        ),
      ]
    )
    XCTAssertEqual(
      save.items, Save.start().items
    )
    save = try save.applying(
      [.leave("mara")]
    )
    XCTAssertEqual(
      save.party.map(\.id), ["Bram"]
    )
  }

  /// What the ledger refuses, changing
  /// nothing: a gift to a stranger, a
  /// stranger's things, more
  /// than they have, a thirteenth
  /// companion, a count of none.
  func testRefused() throws {
    let save = try Save.start().applying(
      [.join("Bram"), .ally("Bram", rope)]
    )
    let stranger = LedgerError.missing(
      "Mara"
    )
    let refused: [(Effect, LedgerError)] = [
      (.leave("Mara"), stranger),
      (
        .ally("Mara", rope),
        .stranger("Mara")
      ),
      (
        .ally(
          "Mara",
          .use(item: "rope", count: 1)
        ),
        stranger
      ),
      (
        .ally(
          "Mara",
          .move(item: "rope", place: nil)
        ),
        stranger
      ),
      (
        .ally(
          "Bram",
          .use(item: "rope", count: 3)
        ),
        .missing("rope")
      ),
      (
        .ally(
          "Bram",
          .add(item: "rope", count: .max)
        ),
        .tooMany("rope")
      ),
    ]
    for (effect, expected) in refused {
      XCTAssertThrowsError(
        try save.applying([effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, expected
        )
      }
    }
  }

  /// The party holds twelve; one more is
  /// refused.
  func testCrowd() throws {
    let save = try Save.start().applying(
      [.join("Bram"), .ally("Bram", rope)]
    )
    let crowd = (1..<Companion.most).map {
      Effect.join("c\($0)")
    }
    let full = try save.applying(crowd)
    XCTAssertEqual(
      full.party.count, Companion.most
    )
    XCTAssertThrowsError(
      try full.applying(
        [
          .ally(
            "Bram",
            .add(item: "rope", count: 0)
          ),
        ]
      )
    )
    XCTAssertThrowsError(
      try full.applying([.join("Last")])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .tooMany("Last")
      )
    }
  }

  /// The tools write a companion's change
  /// with `who`, trimmed; `who` on a
  /// change to health, or a `join` with no
  /// one, is refused.
  func testTools() throws {
    let effects: [Effect] = [
      .join("Bram"),
      .leave("Bram"),
      .ally("Bram", rope),
      .ally(
        "Bram", .use(item: "rope", count: 1)
      ),
      .ally(
        "Bram",
        .move(item: "rope", place: "coiled")
      ),
    ]
    let step = Step.stage(
      action: "camp", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    var tool = ToolEffect(.join(" Bram \n"))
    XCTAssertEqual(
      try tool.effect(), .join("Bram")
    )
    tool = ToolEffect(.hurt(1))
    tool.who = "Bram"
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(.join(" "))
    XCTAssertThrowsError(try tool.effect())
    XCTAssertNil(Trade(.limit(1)))
  }

  /// Receipts name the companion, and the
  /// changes save and read back the same.
  func testReceipts() throws {
    let effects: [Effect] = [
      .join("Bram"),
      .ally("Bram", rope),
      .leave("Bram"),
    ]
    XCTAssertEqual(
      effects.map(\.receipt),
      [
        "Bram joined you",
        "Rope +2 (Bram)",
        "Bram left",
      ]
    )
    let data = try JSONEncoder().encode(
      effects
    )
    XCTAssertEqual(
      try JSONDecoder().decode(
        [Effect].self, from: data
      ),
      effects
    )
  }

  /// A turn that changes a companion's
  /// things is saved with them; the
  /// review reads only the character's
  /// own, and the next prompts list the
  /// party.
  func testTurn() async throws {
    let game = kit.campaign()
    let give: [Effect] = [
      .join("Bram"),
      .use(item: "arrow", count: 2),
      .ally(
        "Bram", .add(item: "arrow", count: 2)
      ),
    ]
    let narrator = ScriptNarrator([
      .stage(action: "give", effects: give),
      .finish(kit.done),
    ])
    let reviewer = ScriptReviewer([
      .changes(
        [.use(item: "arrow", count: 2)],
        evidence: "You hand Bram two."
      ),
    ])
    try await kit
      .runner(narrator, reviewer: reviewer)
      .play("Give", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.log.last?.effects, give
    )
    let listed = "Bram: arrow ×2"
    XCTAssertEqual(
      ChatGPT.party(save.party), listed
    )
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: Pending(
          id: "t", start: 1, message: "Wait"
        ),
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains(
        "Companions: " + listed
      )
    )
    var asked = await reviewer.requests[0]
    XCTAssertEqual(asked.party, [])
    asked.party = save.party
    XCTAssertTrue(
      ChatGPT.reading(asked).contains(listed)
    )
  }
}
