@testable import OneVeryLastStory
import XCTest

/// Stages that only place things don't
/// decide where a correction goes.
@MainActor
final class PlacingTests: XCTestCase {
  private let kit = TurnKit()
  private let draw = Effect.move(
    item: Gear.dagger.rawValue,
    place: "in your hand"
  )

  /// A dagger drawn, a climb costing 2 HP,
  /// then a fall told as 3 HP that the
  /// reviewer reads as 1 (with the climb's
  /// 2): drawing only places the dagger, so
  /// the correction isn't split by the
  /// climb's cost. The draw stays first and
  /// the fix lands where the fall was.
  func testPlacingDoesntSplitCorrection()
    async throws {
    let game = kit.campaign()
    let narrator = ScriptNarrator(
      [
        .stage(
          action: "draw", effects: [draw]
        ),
        .roll(
          Request(
            action: "climb",
            label: "Climb",
            target: 5,
            cost: [.hurt(2)]
          )
        ),
        .stage(
          action: "fall", effects: [.hurt(3)]
        ),
        .finish(kit.done),
      ],
      fixes: [
        Correction(
          effects: [draw, .hurt(1)],
          text: ["Done."]
        ),
      ]
    )
    let read = [Effect.hurt(2), .hurt(1)]
    let reviewer = ScriptReviewer([
      .changes(read, evidence: "1"),
      .changes(read, evidence: "1"),
    ])
    let die = FakeDie([9])
    let runner = kit.runner(
      narrator, die, reviewer: reviewer
    )
    try await runner.play("Climb", in: game)
    XCTAssertEqual(
      game.save?.log.last?.effects,
      [draw, .hurt(2), .hurt(1)]
    )
    XCTAssertEqual(game.save?.health, 7)
    XCTAssertEqual(
      game.save?.placed.map(\.place),
      ["in your hand"]
    )
    XCTAssertEqual(die.rolls, 1)
  }

  /// With no change of the narrator's to
  /// replace, a correction goes where its
  /// first stage was (before a later cost),
  /// or after every cost if it had none.
  func testFixWithoutChanges() throws {
    let torch = Effect.add(
      item: "torch", count: 1
    )
    let cost = Stage(
      action: "climb",
      effects: [.hurt(2)],
      isCost: true
    )
    let fix = Stage(
      action: "correction", effects: [torch]
    )
    let wait = Stage(
      action: "wait", effects: []
    )
    XCTAssertEqual(
      try TurnRunner.stages(
        [wait, cost], fixed: [torch]
      ),
      [fix, cost]
    )
    XCTAssertEqual(
      try TurnRunner.stages(
        [cost], fixed: [torch]
      ),
      [cost, fix]
    )
  }
}
