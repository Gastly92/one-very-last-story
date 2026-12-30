@testable import OneVeryLastStory
import XCTest

/// A Guardian that can't be read, or
/// reached: no harm is ever saved on that.
@MainActor
final class GuardianFailTests: XCTestCase {
  private let harm = HarmKit()

  private var hit: Step {
    .finish(harm.ending("Go", harm.arrow))
  }

  /// Unusable twice, the harm is dropped,
  /// with a note for the player and the
  /// narrator.
  func testDropped() async throws {
    let game = harm.campaign()
    let die = FakeDie([8])
    let start = Step.stage(
      action: "cold",
      effects: [
        .afflict(harm.chill),
        .add(item: "bell", count: 1),
      ]
    )
    try await harm.runner(
      [start, hit],
      ScriptTable(
        read: .changes(
          [.add(item: "bell", count: 1)],
          evidence: ""
        )
      ),
      die
    )
    .play("Look", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(die.rolls, 0)
    XCTAssertTrue(save.conditions.isEmpty)
    XCTAssertEqual(
      save.items.last?.item, "bell"
    )
    XCTAssertNil(save.log[0].hits)
    XCTAssertEqual(
      save.turnRows[0].notes,
      [
        "Keeper agreed",
        "Guardian couldn’t be read; "
          + "nothing hurt you",
        "Waited 0 seconds",
        "Refused: the script called no tool",
        "Refused: the script called no tool",
      ]
    )
    XCTAssertTrue(
      ChatGPT.story(save)
        .hasSuffix(ChatGPT.unharmed)
    )
  }

  /// Asked again, one that fits counts:
  /// answers with no defense, by a layer
  /// that isn't there, or by a broken one,
  /// don't.
  func testAskedAgain() async throws {
    var worn = harm.save
    worn.layers[0].now = 0
    let game = harm.campaign(worn)
    let good = harm.met(by: "Grit", .die(4))
    try await harm.runner(
      [hit],
      ScriptTable([Guarding(), good]),
      FakeDie([5, 1])
    )
    .play("Look", in: game)
    XCTAssertEqual(game.save?.health, 2)
    XCTAssertEqual(
      game.save?.log[0].mark?.notes,
      [
        "the Guardian's answer: it names "
          + "no defense",
      ]
    )
    let peril = Peril(
      message: "",
      text: [],
      layers: worn.layers,
      items: [],
      blow: "an arrow",
      conditions: []
    )
    XCTAssertEqual(
      peril.problem(
        with: harm.met(by: "Ward", .immune)
      ),
      "there's no layer Ward"
    )
    XCTAssertEqual(
      peril.problem(
        with: harm.met(by: "Mail", .immune)
      ),
      "Mail is broken"
    )
  }

  /// With no answer at all the turn is
  /// kept, can't be dropped, and goes on
  /// once there's one.
  func testUnreached() async throws {
    let game = harm.campaign()
    let die = FakeDie([5, 1])
    let table = ScriptTable(
      [nil, harm.met(by: "Mail", .die(4))]
    )
    let runner = harm.runner(
      [hit], table, die
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    let pending = try XCTUnwrap(
      game.save?.pending
    )
    XCTAssertFalse(pending.canDrop)
    XCTAssertEqual(die.rolls, 0)
    XCTAssertThrowsError(
      try runner.discard(game)
    ) {
      XCTAssertEqual(
        $0 as? TurnError, .rolled
      )
    }
    try await runner.resume(game)
    XCTAssertEqual(game.save?.health, 6)
  }

  /// The Guardian's answer is kept when the
  /// review can't be reached, and isn't
  /// asked for again.
  func testKeptWithoutReview() async {
    let game = harm.campaign()
    let table = DeafKeeper(
      answer: harm.met(by: "Mail", .immune)
    )
    let runner = TurnRunner(
      narrator: ScriptNarrator([hit]),
      reviewer: table,
      store: harm.kit.store
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertEqual(
      game.save?.pending?.guarded,
      table.answer
    )
  }
}

/// A review that can't be reached beside a
/// Guardian that can.
private struct DeafKeeper: Reviewer {
  let answer: Guarding

  func review(
    _: ReviewRequest
  ) throws -> Review {
    throw ReviewDown()
  }

  func guarding(_: Peril) -> Guarding {
    answer
  }
}
