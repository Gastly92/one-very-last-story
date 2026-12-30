@testable import OneVeryLastStory
import XCTest

/// Meals and the harm of missing them: what
/// the judge keeps, what begins with a turn,
/// and a need left critical.
@MainActor
final class StarvingTests: XCTestCase {
  private let kit = TimeKit()

  /// The judge can keep the Keeper's meal,
  /// and the food with it; what isn't on
  /// the sheet is left out of its reading.
  func testJudgeKeepsMeal() async throws {
    let bread = Effect.use(
      item: Gear.gold.rawValue, count: 1
    )
    let meal = Effect.restores("Hunger", 20)
    let next = try await kit.play(
      kit.save(hungry: 900),
      10,
      [],
      table: ScriptTable(
        read: .changes(
          [
            bread, meal,
            .restores("Luck", 1),
          ],
          evidence: "",
          minutes: 10
        ),
        ruling: .review
      )
    )
    XCTAssertEqual(next.needs[0].since, 0)
    XCTAssertEqual(
      next.log[0].mark?.outcome, .review
    )
    XCTAssertEqual(
      next.log[0].effects.last?.receipt,
      "Hunger: fine"
    )
  }

  /// A need or a pool that begins with the
  /// turn is the narrator's alone.
  func testBegins() async throws {
    let effects: [Effect] = [
      .need(Want(name: "Thirst", lasts: 60)),
      .restores("Thirst", 5),
      .power(
        .grow(
          pool: "Rage",
          amount: 3,
          refill: Refill(how: "in a fight")
        )
      ),
      .restores("Rage", 1),
    ]
    let next = try await kit.play(
      kit.save(), 90, effects, read: []
    )
    XCTAssertEqual(
      next.log[0].mark?.outcome, .agreed
    )
    XCTAssertEqual(next.needs[2].since, 0)
    XCTAssertEqual(
      next.pools.last?.refill?.how,
      "in a fight"
    )
    XCTAssertEqual(
      next.story.last?.text, "Rage +1"
    )
  }

  /// A need critical as the turn began does
  /// harm by the clock, off the innermost
  /// layer; one that only turned critical
  /// doesn't yet.
  func testStarves() async throws {
    let hungry = try await kit.play(
      kit.save(hungry: 1300), 400
    )
    XCTAssertNil(hungry.log[0].hits)
    XCTAssertEqual(
      hungry.needs[0].stage, .critical
    )
    let table = ScriptTable(
      [Guarding()],
      read: .changes(
        [], evidence: "", minutes: 500
      )
    )
    let next = try await kit.play(
      hungry, 500, table: table, dice: [3]
    )
    XCTAssertEqual(
      next.layers.map(\.now), [4, 3]
    )
    XCTAssertEqual(
      next.log[1].hits?.map(\.summary),
      ["Hunger: harm 3"]
    )
    XCTAssertEqual(next.needs[0].worn, 20)
    let perils = await table.perils
    XCTAssertEqual(
      perils.map {
        $0.conditions.map(\.name)
      },
      [["Hunger"]]
    )
  }

  /// A bite in time stops it, and so does a
  /// layer that keeps it off.
  func testSpared() async throws {
    let start = kit.save(hungry: 1440)
    let bite = Effect.restores("Hunger", 3)
    let fed = try await kit.play(
      start, 500, [bite]
    )
    XCTAssertNil(fed.log[0].hits)
    XCTAssertEqual(fed.health, 10)
    let kept = try await kit.play(
      start,
      500,
      table: ScriptTable(
        [
          Guarding(
            stops: [
              Guarding.Stop(
                name: "Hunger",
                layer: "Mail"
              ),
            ]
          ),
        ],
        read: .changes(
          [], evidence: "", minutes: 500
        )
      )
    )
    XCTAssertEqual(kept.health, 10)
    XCTAssertEqual(
      kept.story.last?.text,
      "Hunger: Mail stops it"
    )
  }
}
