@testable import OneVeryLastStory
import XCTest

/// Skills' numbers, and companions' skills:
/// the ledger's rules, the tools' changes
/// and what the story shows.
final class StrengthTests: XCTestCase {
  private func gift(
    _ name: String,
    _ bonus: Int? = nil,
    note: String = ""
  ) -> Trait {
    Trait(
      name: name,
      kind: .skill,
      note: note,
      bonus: bonus
    )
  }

  private func learn(
    _ trait: Trait
  ) -> Effect {
    .power(.learn(trait))
  }

  private func rate(
    _ skill: String,
    _ bonus: Int
  ) -> Effect {
    .power(
      .rate(skill: skill, bonus: bonus)
    )
  }

  /// The character with a sword, and Mira.
  private func save() throws -> Save {
    try Save.start().applying([
      learn(gift("Swordplay", 7)),
      .join("Mira"),
      .teach(
        "Mira", .learn(gift("Nimble", 4))
      ),
    ])
  }

  /// A number is held from -5 to 10. A
  /// skill learned again with none (or 0,
  /// which a model fills in) keeps the one
  /// it had; only `rate` makes it 0.
  func testNumbers() throws {
    var save = try save().applying(
      [
        learn(
          gift("swordplay", note: "Rusty.")
        ),
      ]
    )
    XCTAssertEqual(save.traits[0].bonus, 7)
    XCTAssertEqual(
      save.traits[0].note, "Rusty."
    )
    save = try save.applying(
      [learn(gift("Swordplay", 0))]
    )
    XCTAssertEqual(
      save.traits[0].strength, "+7"
    )
    for (asked, shown) in [
      (0, "0"), (99, "+10"), (-99, "−5"),
    ] {
      save = try save.applying(
        [rate(" SWORDPLAY ", asked)]
      )
      XCTAssertEqual(
        save.traits[0].strength, shown
      )
    }
    save = try save.applying(
      [learn(gift("Sums", 40))]
    )
    XCTAssertEqual(
      save.traits[1].bonus, 10
    )
    XCTAssertNil(gift("Hum").strength)
    XCTAssertThrowsError(
      try save.applying([rate("Song", 1)])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError, .missing("Song")
      )
    }
  }

  /// The story says from what to what a
  /// number went, for either list, and
  /// nothing when it stayed.
  func testSpelling() throws {
    let told = try save().spelling([
      rate("swordplay", 3),
      rate("Swordplay", 3),
      learn(gift("Swordplay", 5)),
      learn(gift("Sums", 2)),
      learn(gift("Hum")),
      rate("Hum", -1),
      .teach(
        "mira",
        .rate(skill: "nimble", bonus: 5)
      ),
      .teach("Mira", .forget("Nimble")),
      .hurt(1),
    ])
    XCTAssertEqual(
      told.map(\.receipt),
      [
        "Swordplay +7 to +3",
        "Learned: Swordplay +5",
        "Swordplay +3 to +5",
        "Learned: Sums +2",
        "Learned: Hum",
        "Hum 0 to −1",
        "Nimble +4 to +5 (mira)",
        "Lost: Nimble (Mira)",
        "Harm 1",
      ]
    )
    XCTAssertEqual(
      rate("Swordplay", 3).receipt,
      "Swordplay to +3"
    )
    let data = try JSONEncoder().encode(told)
    XCTAssertEqual(
      try JSONDecoder().decode(
        [Effect].self, from: data
      ),
      told
    )
  }

  /// A companion's skills are a short
  /// list, with no pools; someone who
  /// isn't in the party has none.
  func testCompanions() throws {
    var sword = gift("Blink", 1)
    sword.pool = "Mana"
    sword.cost = 2
    let save = try save().applying(
      [.teach("mira", .learn(sword))]
    )
    XCTAssertEqual(
      save.party[0].traits,
      [gift("Nimble", 4), gift("Blink", 1)]
    )
    XCTAssertEqual(
      save.skilled.map(\.name), ["Mira"]
    )
    XCTAssertEqual(save.skills(of: "Bo"), [])
    let extra = (2..<Trait.few).map {
      Effect.teach(
        "Mira", .learn(gift("s\($0)"))
      )
    }
    let full = try save.applying(extra)
    let refused: [(Effect, LedgerError)] = [
      (
        .teach("Mira", .learn(gift("Hum"))),
        .tooMany("Hum")
      ),
      (
        .teach("Mira", .learn(gift(" "))),
        .missing(" ")
      ),
      (
        .teach("Bo", .forget("Hum")),
        .missing("Bo")
      ),
      (
        .teach(
          "Mira",
          .spend(pool: "Mana", amount: 1)
        ),
        .missing("Mana")
      ),
    ]
    for (effect, expected) in refused {
      XCTAssertThrowsError(
        try full.applying([effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, expected
        )
      }
    }
  }

  /// The tools write each change and read
  /// it back; a `rate` needs its number,
  /// and a pool is only the character's.
  func testTools() throws {
    let effects: [Effect] = [
      learn(gift("Swordplay", 7)),
      rate("Swordplay", 0),
      .teach(
        "Mira", .learn(gift("Nimble", 4))
      ),
      .teach(
        "Mira",
        .rate(skill: "Nimble", bonus: -1)
      ),
      .teach("Mira", .forget("Nimble")),
    ]
    let step = Step.stage(
      action: "learn", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    var tool = ToolEffect(
      rate("Swordplay", 1)
    )
    tool.skill?.bonus = nil
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(
      .power(.grow(pool: "Mana", amount: 1))
    )
    tool.who = "Mira"
    XCTAssertThrowsError(
      try tool.effect()
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("grow")
      )
    }
  }

  /// A save keeps numbers and companions'
  /// skills, and one from before 0.8.0
  /// opens with none.
  func testSaved() throws {
    let save = try save()
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
    let old = Data(
      #"{"name": "Bram", "items": []}"#.utf8
    )
    XCTAssertEqual(
      try JSONDecoder().decode(
        Companion.self, from: old
      ),
      Companion(name: "Bram", items: [])
    )
  }

  /// A skill at 0 has nothing to add.
  func testNothingToAdd() {
    let roll = Roll(
      action: "a",
      label: "Jump",
      target: 9,
      result: 9,
      strength: "Jumping",
      bonus: 0
    )
    XCTAssertEqual(roll.sum, "9")
    XCTAssertTrue(roll.passed)
  }

  /// Neither list's changes are the
  /// review's to count.
  func testNotCounted() {
    let effect = Effect.teach(
      "Mira", .forget("Nimble")
    )
    XCTAssertFalse(effect.counts)
    XCTAssertFalse(effect.wounds)
    XCTAssertFalse(effect.reshapes)
  }
}
