@testable import OneVeryLastStory
import XCTest

/// Harm that lasts: how it starts, wears by
/// the clock at the innermost layers, and
/// ends.
@MainActor
final class ConditionTests: XCTestCase {
  private let harm = HarmKit()

  /// The character, already chilled for
  /// `worn` minutes.
  private func chilled(
    _ worn: Int = 0
  ) -> Save {
    var save = harm.save
    save.conditions = [harm.chill]
    save.conditions[0].worn = worn
    return save
  }

  /// Plays a turn of `minutes` on `save`,
  /// with `effects` staged and read.
  private func play(
    _ save: Save,
    _ minutes: Int,
    _ guarding: Guarding = Guarding(),
    dice: [Int] = [],
    effects: [Effect] = [],
    read: [Effect] = []
  ) async throws -> Save {
    let game = harm.campaign(save)
    try await harm.runner(
      [
        .stage(
          action: "do", effects: effects
        ),
        .finish(harm.ending()),
      ],
      ScriptTable(
        [guarding],
        read: .changes(
          read,
          evidence: "",
          minutes: minutes
        )
      ),
      FakeDie(dice)
    )
    .play("Go on", in: game)
    return try XCTUnwrap(game.save)
  }

  /// Rolled as often as the minutes bring
  /// it round, off the innermost layer
  /// first, the rest of the time kept.
  func testWearsByTheClock() async throws {
    let save = try await play(
      chilled(8), 17, dice: [3, 4]
    )
    XCTAssertEqual(
      save.layers.map(\.now), [3, 0]
    )
    XCTAssertEqual(
      save.conditions[0].worn, 5
    )
    XCTAssertEqual(
      save.log[0].hits?.map(\.summary),
      ["Chill: harm 3 + 4 = 7"]
    )
    let calm = try await play(chilled(), 9)
    XCTAssertNil(calm.log[0].hits)
    XCTAssertEqual(
      calm.conditions[0].worn, 9
    )
  }

  /// One that starts this turn isn't rolled
  /// yet; a layer that keeps it off stops it
  /// from starting, or from being rolled.
  func testStartsAndStops() async throws {
    let start = Effect.afflict(harm.chill)
    var save = try await play(
      harm.save, 60, effects: [start]
    )
    XCTAssertEqual(
      save.conditions, [harm.chill]
    )
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(
      save.story.last?.text, "Chill sets in"
    )
    let warm = Guarding(
      stops: [
        Guarding.Stop(
          name: "chill", layer: "Mail"
        ),
      ]
    )
    save = try await play(
      harm.save,
      60,
      warm,
      effects: [
        start, .relieve("Chill"), start,
      ]
    )
    XCTAssertTrue(save.conditions.isEmpty)
    XCTAssertTrue(
      save.log[0].effects.isEmpty
    )
    XCTAssertEqual(
      save.story.last?.text,
      "Chill: Mail stops it"
    )
    save = try await play(
      chilled(), 60, warm
    )
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(
      save.conditions[0].worn, 0
    )
  }

  /// The narrator ends it, and the review
  /// must agree; what began and ended in
  /// one turn is the narrator's alone.
  func testEnds() async throws {
    let over = Effect.relieve("chill")
    let save = try await play(
      chilled(9),
      60,
      effects: [over],
      read: [over]
    )
    XCTAssertTrue(save.conditions.isEmpty)
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(
      save.log[0].mark?.outcome, .agreed
    )
    XCTAssertEqual(
      save.story.last?.text, "Chill is over"
    )
    XCTAssertFalse(
      chilled().agrees([over], with: [])
    )
    XCTAssertFalse(
      chilled().agrees([], with: [over])
    )
    let brief = try await play(
      harm.save,
      60,
      effects: [.afflict(harm.chill), over],
      read: [over]
    )
    XCTAssertEqual(
      brief.log[0].mark?.outcome, .agreed
    )
    XCTAssertTrue(brief.conditions.isEmpty)
  }

  /// It can kill, as a blow can.
  func testKills() async throws {
    var start = chilled(9)
    start.layers[0].now = 0
    start.layers[1].now = 1
    let game = harm.campaign(start)
    try await harm.runner(
      [
        .finish(harm.ending()),
        .finish(harm.ending("The end.")),
      ],
      ScriptTable(
        [Guarding()],
        fates: [
          Fate(isFinal: true, reason: ""),
        ],
        read: .changes(
          [], evidence: "", minutes: 1
        )
      ),
      FakeDie([2])
    )
    .play("Wait", in: game)
    XCTAssertEqual(game.save?.isOver, true)
  }

  /// A correction that starts one has the
  /// Guardian asked again.
  func testCorrectionAsksAgain()
    async throws {
    let game = harm.campaign(chilled())
    let fever = Condition(
      name: "Fever",
      die: 4,
      every: 60,
      ends: "rest"
    )
    let gold = Effect.gainGold(1)
    let table = ScriptTable(
      [Guarding(), Guarding()],
      read: .changes([gold], evidence: "")
    )
    try await harm.runner(
      [.finish(harm.ending())],
      table,
      FakeDie([]),
      fixes: [
        Correction(
          effects: [gold, .afflict(fever)],
          text: ["You shiver."]
        ),
      ]
    )
    .play("Look", in: game)
    let perils = await table.perils
    XCTAssertEqual(
      perils.map(\.conditions.count), [1, 2]
    )
    XCTAssertEqual(
      game.save?.conditions.map(\.name),
      ["Chill", "Fever"]
    )
  }
}
