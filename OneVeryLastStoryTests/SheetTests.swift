@testable import OneVeryLastStory
import XCTest

/// Pools and skills: the ledger's rules
/// for them, the tools' changes and
/// receipts.
final class SheetTests: XCTestCase {
  private let spark = Trait(
    name: "Spark",
    kind: .ability,
    note: "Lights a flame.",
    pool: "Mana",
    cost: 2
  )

  private let hum = Trait(
    name: "Hum", kind: .skill, note: ""
  )

  private func grow(
    _ pool: String,
    _ amount: Int
  ) -> Effect {
    .power(.grow(pool: pool, amount: amount))
  }

  private func spend(
    _ amount: Int
  ) -> Effect {
    .power(
      .spend(pool: "mana", amount: amount)
    )
  }

  private func restore(
    _ amount: Int
  ) -> Effect {
    .power(
      .restore(pool: "MANA", amount: amount)
    )
  }

  /// A new pool starts full; it pays what
  /// it has, refills no further than full
  /// and grows with as much more in it,
  /// its name in any case.
  func testPools() throws {
    var save = try Save.start().applying(
      [grow(" Mana ", 6), spend(4)]
    )
    XCTAssertEqual(
      save.pools,
      [Pool(name: "Mana", now: 2, full: 6)]
    )
    XCTAssertEqual(
      save.pools[0].label, "2 of 6"
    )
    save = try save.applying(
      [grow("mana", 2), restore(1)]
    )
    XCTAssertEqual(
      save.pools,
      [Pool(name: "Mana", now: 5, full: 8)]
    )
    save = try save.applying(
      [restore(50), grow("Mana", .max)]
    )
    XCTAssertEqual(
      save.pools.map(\.full), [Pool.ceiling]
    )
    XCTAssertEqual(
      save.pools.map(\.now),
      [Pool.ceiling]
    )
    save = try save.applying(
      [grow("Luck", .max)]
    )
    XCTAssertEqual(
      save.pools.last?.now, Pool.ceiling
    )
  }

  /// A skill is learned once, changed
  /// under its name in any case, and
  /// lost; a cost with no pool is dropped.
  func testSkills() throws {
    var loose = spark
    loose.pool = " "
    let changed = Trait(
      name: "SPARK", kind: .passive, note: ""
    )
    var save = try Save.start().applying(
      [
        grow("mana", 3),
        .power(.learn(loose)),
      ]
    )
    XCTAssertNil(save.traits[0].price)
    save = try save.applying(
      [.power(.learn(spark))]
    )
    XCTAssertEqual(
      save.traits[0].price, "2 mana"
    )
    save = try save.applying(
      [.power(.learn(changed))]
    )
    XCTAssertEqual(save.traits, [changed])
    save = try save.applying(
      [.power(.forget(" spark "))]
    )
    XCTAssertEqual(save.traits, [])
  }

  /// What the ledger refuses, changing
  /// nothing: an unknown pool or skill,
  /// more than the pool has, nameless
  /// ones, and an amount of none.
  func testRefused() throws {
    let save = try Save.start().applying(
      [grow("Mana", 3)]
    )
    let nameless = Trait(
      name: " ", kind: .skill, note: ""
    )
    var vigor = spark
    vigor.pool = "Stamina"
    let refused: [(Effect, LedgerError)] = [
      (spend(4), .missing("mana")),
      (spend(0), .notPositive),
      (restore(0), .notPositive),
      (grow("Mana", 0), .notPositive),
      (grow(" ", 1), .missing(" ")),
      (
        .power(
          .spend(pool: "Luck", amount: 1)
        ),
        .missing("Luck")
      ),
      (
        .power(.forget("Spark")),
        .missing("Spark")
      ),
      (
        .power(.learn(nameless)),
        .missing(" ")
      ),
      (
        .power(.learn(vigor)),
        .missing("Stamina")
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

  /// Six pools and thirty skills at most;
  /// one more of either is refused, a
  /// change to one kept still lands.
  func testFull() throws {
    let pools = (0..<Pool.most).map {
      grow("p\($0)", 1)
    }
    let skills = (0..<Trait.most).map {
      Effect.power(
        .learn(
          Trait(
            name: "s\($0)",
            kind: .skill,
            note: ""
          )
        )
      )
    }
    let full = try Save.start().applying(
      pools + skills + [grow(" P0 ", 1)]
    )
    XCTAssertEqual(full.pools[0].full, 2)
    XCTAssertThrowsError(
      try full.applying([grow("More", 1)])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .tooMany("More")
      )
    }
    XCTAssertThrowsError(
      try full.applying(
        [.power(.learn(hum))]
      )
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .tooMany("Hum")
      )
    }
  }

  /// The tools write each change and read
  /// it back; one without its pool,
  /// amount or skill's name is refused.
  func testTools() throws {
    let effects: [Effect] = [
      spend(2),
      restore(1),
      grow("Mana", 2),
      .power(.learn(spark)),
      .power(.forget("Spark")),
    ]
    let step = Step.stage(
      action: "cast", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    var tool = ToolEffect(spend(2))
    tool.amount = nil
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(grow(" ", 2))
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(.power(.forget(" ")))
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(.power(.learn(spark)))
    tool.skill = nil
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(spend(2))
    tool.who = "Bram"
    XCTAssertThrowsError(try tool.effect())
    // A blank `who` is no one: ChatGPT
    // fills it in.
    tool.who = " "
    XCTAssertEqual(
      try tool.effect(), spend(2)
    )
    let json = Data(
      #"{"name": "Hum", "kind": "odd"}"#.utf8
    )
    let odd = try JSONDecoder().decode(
      ToolTrait.self, from: json
    )
    XCTAssertEqual(odd.trait, hum)
  }

  /// Receipts say what changed, and the
  /// changes save and read back the same.
  func testReceipts() throws {
    let effects: [Effect] = [
      spend(2),
      restore(1),
      grow("Mana", 2),
      .power(.learn(spark)),
      .power(.forget("Spark")),
    ]
    XCTAssertEqual(
      effects.map(\.receipt),
      [
        "mana −2",
        "MANA +1",
        "Mana grows by 2",
        "Learned: Spark",
        "Lost: Spark",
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
}
