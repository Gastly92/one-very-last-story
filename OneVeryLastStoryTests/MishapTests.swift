@testable import OneVeryLastStory
import XCTest

/// Tries at a turn that stopped, or were
/// dropped, are kept for the report.
@MainActor
final class MishapTests: XCTestCase {
  private let kit = TurnKit()

  /// A try that stops is kept with what it
  /// had; dropping the turn is kept too, and
  /// only the first counts as a stop.
  func testKept() async throws {
    let game = kit.campaign()
    var save = try XCTUnwrap(game.save)
    var turn = Pending(
      id: "t", start: 0, message: "Wait"
    )
    turn.refused = ["`change`: no"]
    save.pending = turn
    game.keep(save)
    let runner = kit.runner(LoopNarrator())
    let problem = await Backstage().run(
      { throw TurnError.stale },
      with: runner,
      in: game
    )
    XCTAssertNotNil(problem)
    try runner.discard(game)
    save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.mishaps.map(\.code),
      ["TurnError.stale", Mishap.dropped]
    )
    XCTAssertEqual(save.stops, 1)
    let first = save.mishaps[0]
    XCTAssertEqual(first.message, "Wait")
    XCTAssertEqual(
      first.refused, ["`change`: no"]
    )
    XCTAssertFalse(first.isDrafted)
    XCTAssertEqual(
      [
        first.revision, first.steps,
        first.rolls,
      ],
      [0, 0, 0]
    )
    XCTAssertEqual(first.waited, 0)
  }

  /// With no turn begun only the code is
  /// known; the newest are kept; a save that
  /// can't be read is left alone.
  func testBounds() throws {
    let game = kit.campaign()
    let runner = kit.runner(LoopNarrator())
    for _ in 0...Mishap.most {
      runner.note(.usageLimit, in: game)
    }
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.mishaps.count, Mishap.most
    )
    XCTAssertEqual(
      save.mishaps[0].code, "usageLimit"
    )
    XCTAssertNil(save.mishaps[0].message)
    game.data = SeedData.unreadable
    runner.note(.refused, in: game)
    XCTAssertEqual(
      game.data, SeedData.unreadable
    )
  }
}
