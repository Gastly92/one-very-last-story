@testable import OneVeryLastStory
import XCTest

/// Pools and skills in play: a new
/// adventure's, what the prompts list,
/// the skills screen's groups, and a
/// turn the judge settles.
@MainActor
final class SheetTurnTests: XCTestCase {
  private let kit = TurnKit()
  private let spark = Trait(
    name: "Spark",
    kind: .ability,
    note: "Lights a flame.",
    pool: "Mana",
    cost: 2
  )
  private let picks = Trait(
    name: "Lockpicking",
    kind: .skill,
    note: "Steady hands."
  )
  private let spent = Effect.power(
    .spend(pool: "Mana", amount: 2)
  )

  /// The sample's character with a pool
  /// of six mana and two skills.
  private var save: Save {
    var gifted = Save.start()
    gifted.pools = [
      Pool(name: "Mana", now: 6, full: 6),
    ]
    gifted.traits = [picks, spark]
    return gifted
  }

  /// `begin`'s pools start full and its
  /// skills are kept. Left out, while
  /// the rest stay: a nameless one, a
  /// pool named again (trimmed, in any
  /// case) and a skill that draws on a
  /// pool that isn't there.
  func testOpening() throws {
    let json = """
      {"title": "Ash", "intro": ["Go."],
      "layers": [{"name": "grit",
      "size": 10}], "items": [],
      "suggestions": ["Wait"],
      "pools": [{"name": "Mana", "size": 6},
      {"name": " mana ", "size": 3},
      {"name": " ", "size": 2}],
      "skills": [{"name": "Spark",
      "kind": "ability",
      "note": "Lights a flame.",
      "pool": " mana", "cost": 2},
      {"name": "Leap", "pool": "Stamina",
      "cost": 1},
      {"name": ""}]}
      """
    let opening = try ChatGPTWriter.opening(
      ToolCall(
        name: "begin",
        arguments: Data(json.utf8)
      )
    )
    let extra = [
      Stack(item: "hat", count: 1),
    ]
    let begun = opening.adding(extra).save
    XCTAssertEqual(begun.items, extra)
    XCTAssertEqual(
      begun.pools,
      [Pool(name: "Mana", now: 6, full: 6)]
    )
    XCTAssertEqual(begun.traits, [spark])
  }

  /// A save keeps pools and skills.
  func testSaved() throws {
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
  }

  /// The prompts list pools and skills,
  /// the newest skills that fit.
  func testPrompt() {
    var full = save
    XCTAssertEqual(
      ChatGPT.powers(full),
      """
      Pools: Mana 6/6
      Skills: Lockpicking (skill): \
      Steady hands.; Spark (ability, \
      2 Mana): Lights a flame.
      """
    )
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: full,
        pending: Pending(
          id: "t", start: 0, message: "Wait"
        ),
        staged: full,
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains("Pools: Mana 6/6")
    )
    let note = String(
      repeating: "n",
      count: Trait.noteLength
    )
    full.traits = (0..<Trait.most).map {
      Trait(
        name: "Skill \($0)",
        kind: .skill,
        note: note
      )
    }
    let listed = ChatGPT.powers(full)
    XCTAssertLessThan(
      listed.count, ChatGPT.skillShare + 40
    )
    XCTAssertTrue(
      listed.contains("Skill 29")
    )
    XCTAssertFalse(
      listed.contains("Skill 0 ")
    )
  }

  /// The skills screen lists abilities,
  /// then skills, then passives, leaving
  /// out a kind with none.
  func testGroups() {
    let groups = save.traits.groups
    XCTAssertEqual(
      groups.map(\.id), ["ability", "skill"]
    )
    XCTAssertEqual(
      groups.map(\.traits),
      [[spark], [picks]]
    )
    XCTAssertEqual(
      Trait.Kind.allCases.map(\.title),
      ["Abilities", "Skills", "Passives"]
    )
  }

  /// A spell's cost is spent from its
  /// pool when the turn is saved; the
  /// review reads only items and health,
  /// so it agrees.
  func testTurn() async throws {
    let game = kit.campaign()
    game.keep(save)
    let narrator = ScriptNarrator([
      .stage(
        action: "cast", effects: [spent]
      ),
      .finish(kit.done),
    ])
    let reviewer = ScriptReviewer([
      .changes([], evidence: "A spark."),
    ])
    try await kit.runner(
      narrator, reviewer: reviewer
    )
    .play("Cast spark", in: game)
    let after = try XCTUnwrap(game.save)
    XCTAssertEqual(after.pools[0].now, 4)
    XCTAssertEqual(
      after.log.last?.effects, [spent]
    )
  }

  /// When the judge keeps the review's
  /// reading, what was spent and learned
  /// stays, as a cost or not, even where
  /// a placing has to go.
  func testJudge() throws {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    let learned = Effect.power(.learn(picks))
    pending.stages = [
      Stage(
        action: "cast",
        effects: [spent],
        isCost: true
      ),
      Stage(
        action: "hit",
        effects: [
          .hurt(1),
          .add(item: "bell", count: 1),
          .move(item: "bell", place: "held"),
          spent,
          learned,
        ]
      ),
    ]
    let kept = try XCTUnwrap(
      TurnRunner.staging(
        [.hurt(2)], of: pending, save
      )
    )
    XCTAssertEqual(
      kept.effects,
      [spent, .hurt(2), spent, learned]
    )
  }
}
