@testable import OneVeryLastStory
import XCTest

/// Needs, pools' ways back and the clock as
/// the models are told them and write them,
/// and as a new adventure starts with them.
@MainActor
final class NeedToolTests: XCTestCase {
  private let hunger = Want(
    name: "Hunger",
    lasts: 480,
    fine: "Fed",
    low: "Peckish",
    critical: "Starving",
    weighs: ["Mana"]
  )

  private func sheet() throws -> Save {
    var save = try Save.start().applying([
      .need(hunger),
      .power(
        .grow(
          pool: "Mana",
          amount: 4,
          refill: Refill(
            how: "with sleep", need: "Sleep"
          )
        )
      ),
      .power(
        .grow(
          pool: "Favor",
          amount: 2,
          refill: Refill(how: "at a shrine")
        )
      ),
      .power(.grow(pool: "Luck", amount: 1)),
    ])
    save.upkeep.needs[0].since = 500
    save.upkeep.clock = 1440 + 845
    return save
  }

  /// The tools write these and read them
  /// back, and so does the save.
  func testRoundTrip() throws {
    let effects: [Effect] = [
      .need(hunger),
      .restores("Hunger", 20),
      .power(
        .grow(
          pool: "Mana",
          amount: 2,
          refill: Refill(
            how: "at sunrise",
            every: 1440,
            first: 360
          )
        )
      ),
    ]
    let step = Step.stage(
      action: "eat", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    XCTAssertEqual(
      try JSONDecoder().decode(
        [Effect].self,
        from: JSONEncoder().encode(effects)
      ),
      effects
    )
    let save = try sheet()
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self,
        from: JSONEncoder().encode(save)
      ),
      save
    )
    XCTAssertEqual(
      effects[0].receipt, "Hunger: noted"
    )
    XCTAssertTrue(effects[0].isNote)
  }

  /// `need` must name one; one that a model
  /// filled in on another change says
  /// nothing.
  func testReadsNeed() throws {
    for json in [
      #"{"kind":"need"}"#,
      #"{"need":{"name":""},"kind":"need"}"#,
    ] {
      XCTAssertThrowsError(
        try JSONDecoder().decode(
          ToolEffect.self,
          from: Data(json.utf8)
        )
        .effect()
      ) {
        XCTAssertEqual(
          $0 as? ToolError, .invalid("need")
        )
      }
    }
    let filled = #"""
      {"kind":"use","item":"bread",
      "amount":1,"need":{"name":""},
      "refill":{"how":""}}
      """#
    XCTAssertEqual(
      try JSONDecoder().decode(
        ToolEffect.self,
        from: Data(filled.utf8)
      )
      .effect(),
      .use(item: "bread", count: 1)
    )
  }

  /// What the narrator sees: each need by
  /// its stage and word, the clock, what's
  /// left of a weighed pool, and how pools
  /// come back.
  func testSheet() throws {
    let text = ChatGPT.sheet(try sheet())
    for line in [
      """
      Needs: Hunger: low ("Peckish"), \
      weighs on Mana
      """,
      "The clock: day 2, 14:05",
      """
      Pools: Mana 3/3 (comes back: with \
      sleep, by itself), Favor 2/2 (comes \
      back: at a shrine), Luck 1/1
      """,
    ] {
      XCTAssertTrue(
        text.contains(line), line
      )
    }
    XCTAssertEqual(
      ChatGPT.time(9 * 60 + 30),
      "day 1, 9:30"
    )
    XCTAssertTrue(
      ChatGPT.upkeep(
        Upkeep(
          needs: [
            Need(
              name: "Air",
              lasts: 60,
              words: ["a", "b", "c"],
              weighs: [],
              since: 180
            ),
          ]
        )
      )
      .contains("Air: critical (\"c\")\n")
    )
  }

  /// A need that's met is told as fine.
  func testFineNeed() throws {
    XCTAssertTrue(
      ChatGPT.sheet(
        try sheet().applying(
          [.restores("Hunger", 20)]
        )
      )
      .contains("Hunger: fine (\"Fed\")")
    )
  }

  /// The narrator is asked to look at the
  /// skills only after a season or more.
  func testFaded() {
    XCTAssertEqual(ChatGPT.faded(nil), "")
    XCTAssertTrue(
      ChatGPT.faded(Upkeep.season)
        .contains("About 3 months went by")
    )
    XCTAssertTrue(
      ChatGPT.faded(Upkeep.day * 30 * 36)
        .contains("About 3 years went by")
    )
  }

  /// The Keeper and the judge see the needs
  /// and pools too, and the Keeper the
  /// turns whose time wasn't counted.
  func testReviewSees() throws {
    let save = try sheet()
    var turn = ReviewRequest(
      message: "Eat",
      layers: save.layers,
      items: save.items,
      rolls: [],
      text: ["You eat."],
      answers: []
    )
    turn.upkeep = save.upkeep
    turn.pools = save.pools
    turn.untimed = ["A long walk."]
    let read = ChatGPT.reading(turn)
    let heard = try ChatGPT.disagreement(
      Dispute(
        turn: turn,
        told: [],
        read: [],
        evidence: ""
      )
    )
    for text in [read, heard] {
      XCTAssertTrue(
        text.contains("Hunger: low")
      )
      XCTAssertTrue(
        text.contains("Favor 2/2")
      )
    }
    XCTAssertTrue(
      read.contains("counted: A long walk.")
    )
  }

  /// An adventure opens with its needs, its
  /// pools' ways back and its time of day;
  /// what doesn't fit is left out.
  func testOpening() throws {
    let json = """
      {"title":"T","intro":["I"],\
      "layers":[{"name":"grit","size":8}],\
      "items":[],"suggestions":["Go"],\
      "time":99999,\
      "needs":[\
      {"name":"Sleep","lasts":960},\
      {"name":"sleep","lasts":60},\
      {"name":"Air"}],\
      "pools":[\
      {"name":"Sleep","size":3},\
      {"name":"Mana","size":4,\
      "refill":{"how":"with sleep",\
      "need":"Sleep","every":0,"first":0}}]}
      """
    let opening = try JSONDecoder().decode(
      Opening.self, from: Data(json.utf8)
    )
    let save = opening.save
    XCTAssertEqual(
      save.needs.map(\.lasts), [960]
    )
    XCTAssertEqual(
      save.upkeep.clock, Upkeep.day - 1
    )
    XCTAssertEqual(
      save.pools.map(\.refill),
      [
        Refill(
          how: "with sleep", need: "Sleep"
        ),
      ]
    )
  }
}
