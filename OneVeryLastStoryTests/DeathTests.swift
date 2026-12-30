@testable import OneVeryLastStory
import XCTest

/// A blow that leaves nothing in any layer:
/// the judge rules, and the narrator tells
/// how it ends.
@MainActor
final class DeathTests: XCTestCase {
  private let harm = HarmKit()
  private let wound = Condition(
    name: "Torn side",
    die: 4,
    every: 5,
    ends: "a healer"
  )

  private var hit: Step {
    .finish(harm.ending("Go", harm.arrow))
  }

  private var guarding: Guarding {
    harm.met(by: "Grit", .through)
  }

  /// A character one blow from the end.
  private var frail: Save {
    var save = harm.save
    save.layers[0].now = 0
    save.layers[1].now = 2
    return save
  }

  /// Spared: one left in the innermost
  /// layer and a harm that lasts, slowed;
  /// the end is told after the harm.
  func testSpared() async throws {
    let game = harm.campaign(frail)
    let table = ScriptTable(
      [guarding],
      fates: [
        Fate(
          isFinal: false,
          reason: "Brave.",
          condition: wound
        ),
      ]
    )
    let die = FakeDie([7])
    try await harm.runner(
      [
        hit,
        .finish(
          harm.ending("You wake.", next: [])
        ),
      ],
      table,
      die
    )
    .play("Charge", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    XCTAssertEqual(
      save.layers.map(\.now), [0, 1]
    )
    XCTAssertEqual(
      save.conditions.map(\.every), [60]
    )
    XCTAssertEqual(
      save.suggestions, ["Run"]
    )
    XCTAssertEqual(die.rolls, 1)
    let trial = await table.trials.first
    XCTAssertEqual(
      trial?.plea, "They were brave."
    )
    XCTAssertEqual(trial?.text, ["Go"])
    checkStory(save)
  }

  /// The end is told after the harm, and
  /// the journal keeps both.
  private func checkStory(_ save: Save) {
    XCTAssertEqual(
      save.story.map(\.text).suffix(6),
      [
        "Go", "An arrow: harm 7",
        "You wake.", "Grit −2", "Grit +1",
        "Torn side sets in",
      ]
    )
    XCTAssertEqual(
      save.journal.map(\.name),
      ["Go", "You wake."]
    )
    XCTAssertEqual(
      save.log[0].gist, "You wake."
    )
    XCTAssertTrue(
      save.turnRows[0].notes.contains(
        "Judge spared you: Brave."
      )
    )
  }

  /// Final: the story is over, whatever the
  /// narrator suggests. No die fits the
  /// blow, so nothing is rolled.
  func testFinal() async throws {
    let game = harm.campaign()
    let die = FakeDie([])
    let drop = Blow(
      what: "the drop", die: nil
    )
    try await harm.runner(
      [
        .finish(harm.ending("Go", drop)),
        .finish(harm.ending("The end.")),
      ],
      ScriptTable(
        [guarding],
        fates: [
          Fate(
            isFinal: true, reason: "Why?"
          ),
        ]
      ),
      die
    )
    .play("Jump", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertTrue(save.isOver)
    XCTAssertEqual(save.health, 0)
    XCTAssertEqual(die.rolls, 0)
    XCTAssertTrue(
      save.story.map(\.text).contains(
        "The drop: deadly"
      )
    )
    XCTAssertTrue(
      save.turnRows[0].notes.contains(
        "Judge ruled the death final: Why?"
      )
    )
  }

  /// Plays the last blow with a judge that
  /// can't be used.
  private func leaveUnruled(
    _ game: Campaign,
    _ die: FakeDie
  ) async throws {
    let first = harm.runner(
      [hit], ScriptTable([guarding]), die
    )
    do {
      try await first.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? ReviewError, .noCall
      )
    }
    let kept = try XCTUnwrap(game.save)
    XCTAssertEqual(kept.health, 2)
    XCTAssertEqual(
      kept.pending?.refused.count, 2
    )
    XCTAssertEqual(
      kept.pending?.canDrop, false
    )
    XCTAssertEqual(
      kept.story.last?.text,
      "An arrow: harm 8"
    )
  }

  /// With no usable ruling, or none at all,
  /// nobody dies: the dice are kept, and
  /// the turn goes on once there's one.
  func testNoRuling() async throws {
    let game = harm.campaign(frail)
    let die = FakeDie([8])
    try await leaveUnruled(game, die)
    let fate = Fate(
      isFinal: false, reason: ""
    )
    let next = harm.runner(
      [
        // Nothing told yet: refused.
        .finish(
          Ending(
            text: [],
            suggestions: [],
            scene: 0
          )
        ),
        .finish(harm.ending("You wake.")),
      ],
      ScriptTable(fates: [nil, fate]),
      die
    )
    do {
      try await next.resume(game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    try await next.resume(game)
    XCTAssertEqual(die.rolls, 1)
    XCTAssertEqual(
      game.save?.layers.map(\.now), [0, 1]
    )
    XCTAssertEqual(
      game.save?.log[0].mark?.refused, 3
    )
  }

  /// Without a Guardian or a judge of its
  /// own (the sample), the outermost layer
  /// meets it and the end is final.
  func testPlainEnd() async throws {
    let game = harm.campaign(frail)
    let runner = TurnRunner(
      narrator: ScriptNarrator(
        [hit, .finish(harm.ending("Gone."))]
      ),
      reviewer: Agreeing(harm.kit.watch),
      store: harm.kit.store,
      cast: FakeDie([8, 4]).cast
    )
    try await runner.play("Go", in: game)
    XCTAssertEqual(game.save?.isOver, true)
    XCTAssertEqual(
      game.save?.log[0].hits?.map(\.summary),
      ["An arrow: harm 8 − 4 (Grit) = 4"]
    )
  }

  /// A ruling for a save that changed
  /// meanwhile is dropped.
  func testStaleRuling() async {
    let game = harm.campaign(frail)
    let gate = Gate()
    let runner = TurnRunner(
      narrator: ScriptNarrator([hit]),
      reviewer: SlowSentence(
        gate: gate, answer: guarding
      ),
      store: harm.kit.store,
      cast: FakeDie([8]).cast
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
}

/// Holds its ruling at the gate.
private struct SlowSentence: Reviewer {
  let gate: Gate
  let answer: Guarding

  func review(_: ReviewRequest) -> Review {
    .changes([], evidence: "")
  }

  func guarding(_: Peril) -> Guarding {
    answer
  }

  func sentence(_: Trial) async -> Fate {
    await gate.pass()
    return Fate(isFinal: true, reason: "")
  }
}
