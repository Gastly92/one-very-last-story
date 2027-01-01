@testable import OneVeryLastStory
import XCTest

/// The Joker before the judge rules on a
/// life: a gust, and a darker way back.
@MainActor
final class JestTests: XCTestCase {
  private let lives = LivesKit()

  private var trial: Trial {
    Trial(
      save: lives.save,
      message: "",
      text: [],
      hits: [],
      plea: "",
      way: lives.way
    )
  }

  private func jested(
    _ jests: [Jest?],
    _ trial: Trial
  ) async -> Jest {
    await lives.fight.runner(
      [],
      JokerTable(jests: jests),
      FakeDie([])
    )
    .jested(trial)
  }

  /// It may do nothing, and nobody waits on
  /// it. It never makes a way, or gives away
  /// what's hidden.
  func testJested() async {
    let jest = Jest(
      gust: "A gust.", way: lives.offer
    )
    let none = Jest()
    for answers in [[], [nil]] as [[Jest?]] {
      let quiet = await jested(
        answers, trial
      )
      XCTAssertEqual(quiet, none)
    }
    let full = await jested([jest], trial)
    XCTAssertEqual(full.gust, "A gust.")
    XCTAssertEqual(full.way?.mark, "His")
    var lost = trial
    lost.way = nil
    let bare = await jested([jest], lost)
    XCTAssertEqual(
      bare, Jest(gust: "A gust.")
    )
    var save = lives.save
    save.others[0].secrets = [
      PlaceKit.ring,
    ]
    var telling = jest
    telling.gust = "A ring falls."
    telling.way?.how = "Sell the ring."
    let hushed = await jested(
      [telling],
      Trial(
        save: save,
        message: "",
        text: [],
        hits: [],
        plea: "",
        way: lives.way
      )
    )
    XCTAssertEqual(hushed, none)
  }

  /// Nothing, unless the hidden roll says
  /// so.
  func testRolled() async throws {
    for die in [10, 11] {
      let game = lives.fight.harm.campaign(
        lives.save
      )
      let table = JokerTable(
        fates: [
          Fate(isDead: false, reason: ""),
        ]
      )
      var runner = lives.fight.runner(
        [
          lives.death()[0],
          lives.tell("Up."),
        ],
        table,
        FakeDie([])
      )
      runner.prank = { die }
      try await runner.play("Go", in: game)
      let hearings = await table.hearings
      XCTAssertEqual(
        hearings, die == 10 ? 1 : 0
      )
      let mark = game.save?.log.last?.mark
      XCTAssertNil(mark?.joker)
      XCTAssertEqual(
        mark?.waited.joking == nil, die == 11
      )
    }
  }

  /// What it did for a story that changed
  /// meanwhile is dropped.
  func testStale() async {
    let game = lives.fight.harm.campaign(
      lives.save
    )
    let gate = Gate()
    var runner = lives.fight.runner(
      lives.death(),
      JokerTable(jests: [nil], gate: gate),
      FakeDie([])
    )
    runner.prank = { 1 }
    let ready = runner
    let playing = Task {
      await TurnRunner.run {
        try await ready.play("Go", in: game)
      }
    }
    await gate.reached()
    let other = lives.fight.save
    game.keep(other)
    await gate.open()
    let problem = await playing.value
    XCTAssertEqual(
      problem, TurnProblem(TurnError.stale)
    )
    XCTAssertEqual(game.save, other)
  }

  /// The sample's does nothing, and a
  /// bargain shows as one.
  func testShown() {
    let sample = Agreeing(
      lives.fight.harm.kit.watch
    )
    XCTAssertEqual(
      sample.jesting(trial), Jest()
    )
    var entry = JokerKit().entry()
    entry.mark = Mark(
      outcome: .agreed,
      questions: 0,
      refused: 0,
      waited: Wait()
    )
    var way = lives.way
    way.isDark = true
    entry.mark?.fate = Fate(
      isDead: true, reason: "So.", way: way
    )
    XCTAssertTrue(
      entry.notes.contains(
        "Judge allowed a dark bargain: So."
      )
    )
  }

  /// Asked once, however often the judge is;
  /// the gust is told with the ruling, and
  /// kept with the turn.
  func testOnce() async throws {
    let game = lives.fight.harm.campaign(
      lives.save
    )
    let fate = Fate(
      isDead: false, reason: "Luck."
    )
    let table = JokerTable(
      jests: [Jest(gust: "A gust.")]
    )
    var first = lives.fight.runner(
      lives.death(), table, FakeDie([])
    )
    first.prank = { 1 }
    do {
      try await first.play("Jump", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertEqual(
        error as? ReviewError, .noCall
      )
    }
    let hearings = await table.hearings
    XCTAssertEqual(hearings, 1)
    XCTAssertEqual(
      game.save?.pending?.jest?.gust,
      "A gust."
    )
    try await resume(game, fate)
  }

  private func resume(
    _ game: Campaign,
    _ fate: Fate
  ) async throws {
    let table = JokerTable(
      jests: [Jest(gust: "Another.")],
      fates: [fate]
    )
    var runner = lives.fight.runner(
      [lives.tell("You land softly.")],
      table,
      FakeDie([])
    )
    runner.prank = { 1 }
    try await runner.resume(game)
    let trials = await table.trials
    XCTAssertEqual(
      trials.map(\.jest.gust), ["A gust."]
    )
    let entry = try XCTUnwrap(
      game.save?.log.last
    )
    XCTAssertEqual(entry.mark?.joker, .gust)
    XCTAssertNotNil(
      entry.mark?.waited.joking
    )
    XCTAssertTrue(
      entry.notes.contains("""
        The Joker stepped in before the \
        ruling
        """)
    )
  }
}
