@testable import OneVeryLastStory
import XCTest

/// The Guardian's answer holds only for what
/// the character has when harm is rolled,
/// and only with layers they have.
@MainActor
final class GuardAgainTests: XCTestCase {
  private let harm = HarmKit()

  private var hit: Step {
    .finish(harm.ending("Go", harm.arrow))
  }

  private var immune: Guarding {
    harm.met(by: "Mail", .immune)
  }

  private func stop(
    _ name: String,
    _ layer: String
  ) -> Guarding {
    Guarding(
      stops: [
        Guarding.Stop(
          name: name, layer: layer
        ),
      ]
    )
  }

  /// A correction that takes away the layer
  /// it chose has it asked again, before
  /// any die is rolled.
  func testCorrectionTakesLayer()
    async throws {
    let gold = Effect.gainGold(1)
    let game = harm.campaign()
    let table = ScriptTable(
      [
        immune,
        harm.met(by: "Grit", .die(4)),
      ],
      read: .changes([gold], evidence: "")
    )
    let die = FakeDie([5, 1])
    try await harm.runner(
      [hit],
      table,
      die,
      fixes: [
        Correction(
          effects: [
            gold,
            .layer(.lose(layer: "Mail")),
          ],
          text: ["The mail falls away."]
        ),
      ]
    )
    .play("Go", in: game)
    let perils = await table.perils
    XCTAssertEqual(
      perils.map { $0.layers.map(\.name) },
      [["Mail", "Grit"], ["Grit"]]
    )
    XCTAssertEqual(die.sides, [8, 4])
    XCTAssertEqual(
      game.save?.layers, [grit(2)]
    )
  }

  private func grit(_ now: Int) -> Layer {
    var layer = Layer("Grit", 6)
    layer.now = now
    return layer
  }

  /// So does the judge taking the Keeper's
  /// reading, where a thing is used up.
  /// With no answer then, nothing is rolled
  /// or saved, and the turn tries again.
  func testJudgeTakesItem() async throws {
    let game = harm.campaign()
    let item = try XCTUnwrap(
      harm.save.items.first
    )
    let used = Effect.use(
      item: item.item, count: item.count
    )
    let table = ScriptTable(
      [
        immune, nil,
        harm.met(by: "Mail", .die(4)),
      ],
      read: .changes([used], evidence: ""),
      ruling: .review
    )
    let die = FakeDie([5, 1])
    let runner = harm.runner(
      [hit],
      table,
      die,
      fixes: [
        Correction(
          effects: [], text: ["It flies."]
        ),
      ]
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    XCTAssertEqual(die.rolls, 0)
    XCTAssertNotNil(game.save?.pending)
    try await runner.resume(game)
    let perils = await table.perils
    XCTAssertEqual(
      perils.map {
        $0.items.contains(item)
      },
      [true, false, false]
    )
    XCTAssertEqual(die.rolls, 2)
    XCTAssertEqual(game.save?.health, 6)
    XCTAssertEqual(
      game.save?.log[0].mark?.outcome,
      .review
    )
  }

  /// A save that changed while it was asked
  /// again is left alone.
  func testStaleAnswer() async {
    let game = harm.campaign()
    let gate = Gate()
    let runner = TurnRunner(
      narrator: ScriptNarrator(
        [hit],
        fixes: [
          Correction(
            effects: [], text: ["It flies."]
          ),
        ]
      ),
      reviewer: SlowGuardian(
        gate: gate, answer: immune
      ),
      store: harm.kit.store
    )
    let playing = Task {
      await TurnRunner.run {
        try await runner.play("Go", in: game)
      }
    }
    await gate.reached()
    let other = harm.save
    game.keep(other)
    await gate.open()
    let problem = await playing.value
    XCTAssertEqual(
      problem, TurnProblem(TurnError.stale)
    )
    XCTAssertEqual(game.save, other)
  }

  /// Lasting harm is kept off only by a
  /// layer that's there and holds: wrong
  /// once, the next answer counts.
  func testNewHarmNeedsALayer()
    async throws {
    let start = Step.stage(
      action: "cold",
      effects: [.afflict(harm.chill)]
    )
    let new = harm.campaign()
    try await harm.runner(
      [start, .finish(harm.ending())],
      ScriptTable(
        [stop("Chill", "Ward"), Guarding()]
      ),
      FakeDie([])
    )
    .play("Go", in: new)
    XCTAssertEqual(
      new.save?.conditions, [harm.chill]
    )
    XCTAssertEqual(
      new.save?.log[0].mark?.notes,
      [
        "the Guardian's answer: there's no "
          + "layer Ward",
      ]
    )
  }

  /// Wrong twice, nothing hurts.
  func testOldHarmNeedsALayer()
    async throws {
    var worn = harm.save
    worn.layers[0].now = 0
    worn.conditions = [harm.chill]
    let old = harm.campaign(worn)
    try await harm.runner(
      [.finish(harm.ending())],
      ScriptTable(
        [
          stop("Chill", "Mail"),
          stop("Fever", "Grit"),
        ],
        read: .changes(
          [], evidence: "", minutes: 10
        )
      ),
      FakeDie([])
    )
    .play("Go", in: old)
    XCTAssertNil(old.save?.log[0].hits)
    XCTAssertEqual(
      old.save?.conditions, [harm.chill]
    )
    XCTAssertEqual(
      old.save?.log[0].mark?.notes,
      [
        "the Guardian's answer: Mail is "
          + "broken",
        "the Guardian's answer: there's no "
          + "lasting harm Fever",
      ]
    )
  }

  /// The last layer can't be lost, so one
  /// who is spared, even after trying
  /// again, always has one left in it.
  func testSparedKeepsALayer()
    async throws {
    let game = harm.campaign()
    let shed = ["Mail", "Grit"].map {
      Step.stage(
        action: $0,
        effects: [.layer(.lose(layer: $0))]
      )
    }
    let drop = Blow(
      what: "the drop", die: nil
    )
    let runner = harm.runner(
      shed + [
        .finish(harm.ending("Go", drop)),
        .finish(harm.ending("You wake.")),
      ],
      ScriptTable(
        [harm.met(by: "Grit", .die(4))],
        fates: [
          nil,
          Fate(isFinal: false, reason: ""),
        ]
      ),
      FakeDie([])
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    try await runner.resume(game)
    XCTAssertEqual(
      game.save?.layers, [grit(1)]
    )
    XCTAssertEqual(game.save?.isOver, false)
    XCTAssertEqual(
      game.save?.log[0].mark?.notes,
      [
        "`change` (Grit lost): Grit is the "
          + "last layer: `shield` another "
          + "before it goes",
      ]
    )
  }
}

/// Reads a found coin and has the judge
/// agree; the Guardian's second answer
/// waits at the gate.
private struct SlowGuardian: Reviewer {
  let gate: Gate
  let answer: Guarding

  func review(_: ReviewRequest) -> Review {
    .changes(
      [.gainGold(1)], evidence: ""
    )
  }

  func judge(_: Dispute) -> Ruling {
    .review
  }

  func guarding(
    _ peril: Peril
  ) async -> Guarding {
    let before = HarmKit().save.items
    if peril.items != before {
      await gate.pass()
    }
    return answer
  }
}
