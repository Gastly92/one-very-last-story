@testable import OneVeryLastStory
import XCTest

/// The Keeper making sheets: in a turn that
/// hurts someone who has none, and between
/// turns.
@MainActor
final class CastingTests: XCTestCase {
  private let fight = FightKit()

  private var hounds: Companion {
    FightKit.sheet(
      "Hounds", [Layer("Hide", 9)]
    )
  }

  /// `fight.save` with hounds that have no
  /// sheet yet.
  private var waiting: Save {
    get throws {
      try fight.save.applying(
        [
          .enter(
            Newcomer(
              name: "Hounds", count: 3
            )
          ),
        ]
      )
    }
  }

  /// A blow for someone the app never heard
  /// of brings them in, and has their sheet
  /// made before anyone answers for them.
  func testSurprise() async throws {
    let table = FightTable(
      wards: [
        fight.met("Hounds", "Hide", .die(4)),
      ],
      sheets: [[hounds, fight.guardsman]]
    )
    let save = try await fight.fought(
      [fight.blow("Hounds")], table, [6, 1]
    )
    XCTAssertEqual(
      save.here.map(\.name),
      ["Guard", "Hounds"]
    )
    XCTAssertEqual(
      save.here[1].layers.map(\.now), [4]
    )
    let castings = await table.castings
    XCTAssertEqual(
      castings.map { $0.people.map(\.name) },
      [["Hounds"]]
    )
    XCTAssertEqual(
      save.log.last?.effects.map(\.receipt),
      ["Hounds", "Hide −5 (Hounds)"]
    )
  }

  /// A thirteenth can't come in: no harm for
  /// them.
  func testNoRoom() {
    var save = fight.save
    save.others = (1...12).map {
      FightKit.sheet(
        "c\($0)", [Layer("Grit", 1)]
      )
    }
    let aimed = Pending(
      id: "t", start: 0, message: "Go"
    )
    .aiming([fight.blow("Last")], on: save)
    XCTAssertTrue(aimed.strikes.isEmpty)
    XCTAssertTrue(aimed.turn.stages.isEmpty)
  }

  /// A sheet that's missing, or an answer
  /// that can't be used, is asked for again,
  /// then plain: more for a crowd.
  func testPlain() async throws {
    let table = FightTable(sheets: [[]])
    let save = try await fight.fought(
      [fight.blow("Hounds", 4)],
      table,
      [1, 1],
      on: waiting
    )
    XCTAssertEqual(
      save.here[1].layers,
      [Layer("Grit", 18)]
    )
    XCTAssertEqual(
      save.log.last?.mark?.notes?.prefix(2),
      [
        "the Keeper's sheets: no sheet for "
          + "Hounds",
        "the script called no tool",
      ]
    )
  }

  /// With no answer the turn is kept.
  func testUnreached() async throws {
    let game = fight.harm.campaign(
      try waiting
    )
    let table = FightTable(sheets: [nil])
    let runner = fight.runner(
      [fight.finish([fight.blow("Hounds")])],
      table,
      FakeDie([])
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("No answer came")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertNotNil(
      game.save?.pending?.draft
    )
  }

  /// Between turns the sheets land in the
  /// story, once.
  func testFurnish() async throws {
    let game = fight.harm.campaign(
      try waiting
    )
    let table = FightTable(
      sheets: [[hounds]]
    )
    let runner = fight.runner(
      [], table, FakeDie([])
    )
    await runner.furnish(game)
    await runner.furnish(game)
    XCTAssertEqual(
      game.save?.here[1].layers,
      hounds.layers
    )
    XCTAssertEqual(
      game.save?.here[1].count, 3
    )
    let asked = await table.castings.count
    XCTAssertEqual(asked, 1)
  }

  /// They don't land in a turn that began
  /// meanwhile, and no answer changes
  /// nothing.
  func testStaleFurnish() async throws {
    let start = try waiting
    let game = fight.harm.campaign(start)
    let gate = Gate()
    let runner = fight.runner(
      [],
      SlowKeeper(gate: gate),
      FakeDie([])
    )
    let work = Task {
      await runner.furnish(game)
    }
    await gate.reached()
    var busy = start
    busy.pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    game.keep(busy)
    await gate.open()
    await work.value
    XCTAssertEqual(game.save, busy)
    game.keep(start)
    let down = fight.runner(
      [],
      FightTable(sheets: [nil]),
      FakeDie([])
    )
    await down.furnish(game)
    XCTAssertEqual(game.save, start)
  }

  /// A turn whose story changed while the
  /// Keeper made a sheet is stale.
  func testStaleTurn() async throws {
    let game = fight.harm.campaign(
      try waiting
    )
    let gate = Gate()
    let runner = fight.runner(
      [fight.finish([fight.blow("Hounds")])],
      SlowKeeper(gate: gate),
      FakeDie([])
    )
    let turn = Task {
      try await runner.play("Go", in: game)
    }
    await gate.reached()
    game.keep(fight.save)
    await gate.open()
    let result = await turn.result
    XCTAssertThrowsError(try result.get()) {
      XCTAssertEqual(
        $0 as? TurnError, .stale
      )
    }
  }

  /// The next turn waits for the work, which
  /// is given up on after a while.
  func testBackstage() async {
    let stage = Backstage()
    await stage.wait()
    var done = false
    stage.start(patience: .zero) {
      try? await Task.sleep(
        for: .seconds(60)
      )
      done = Task.isCancelled
    }
    await stage.wait()
    XCTAssertTrue(done)
  }

  /// Around a turn: what goes wrong is told,
  /// and the missing sheets are made after.
  func testAround() async throws {
    let game = fight.harm.campaign(
      try waiting
    )
    let stage = Backstage()
    let problem = await stage.run(
      { throw TurnError.empty },
      with: fight.runner(
        [],
        FightTable(sheets: [[hounds]]),
        FakeDie([])
      ),
      in: game
    )
    XCTAssertNotNil(problem)
    await stage.wait()
    XCTAssertEqual(game.save?.unmade, [])
  }
}

/// Makes plain sheets, once let through.
private struct SlowKeeper: Reviewer {
  let gate: Gate

  func review(_: ReviewRequest) -> Review {
    .changes([], evidence: "")
  }

  func making(
    _ casting: Casting
  ) async -> [Companion] {
    await gate.pass()
    return casting.plain
  }
}
