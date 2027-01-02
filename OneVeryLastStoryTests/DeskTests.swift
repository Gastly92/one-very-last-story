@testable import OneVeryLastStory
import XCTest

/// Turns belong to the app: one a story,
/// whichever screen shows, tried again when
/// the connection fails.
@MainActor
final class DeskTests: XCTestCase {
  private let kit = DeskKit()

  /// Two stories are played at once; each
  /// keeps its own turn, and a second try at
  /// one that's going does nothing.
  func testTwoAtOnce() async {
    let desk = kit.desk()
    let one = kit.turn.campaign()
    let two = kit.turn.campaign()
    let gate = Gate()
    let slow = kit.runner(
      GateNarrator(
        step: kit.ending, gate: gate
      )
    )
    let first = desk.turn(of: one)
    first.draft = "Wait"
    XCTAssertEqual(first.step, .readying)
    XCTAssertEqual(first.facts, [:])
    first.send(with: slow)
    await gate.reached()
    XCTAssertIdentical(
      desk.turn(of: one), first
    )
    XCTAssertEqual(first.step, .writing)
    XCTAssertEqual(first.draft, "")
    XCTAssertEqual(
      Set(first.facts.keys),
      ["step", "tries", "began", "heard"]
    )
    first.resume(with: slow)
    first.reopen(with: slow)
    let second = desk.turn(of: two)
    XCTAssertFalse(second.isBusy)
    kit.turn.watch.campaign = two
    second.draft = "Go"
    second.send(
      with: kit.runner(
        ScriptNarrator([kit.ending])
      )
    )
    await second.work?.value
    XCTAssertEqual(two.save?.log.count, 1)
    XCTAssertTrue(first.isBusy)
    kit.turn.watch.campaign = one
    await gate.open()
    await first.work?.value
    XCTAssertEqual(one.save?.log.count, 1)
    XCTAssertFalse(first.isBusy)
    XCTAssertNil(first.problem)
  }

  /// What's typed is kept for its own story,
  /// even if the app closes, until it's
  /// taken; a turn that wasn't goes back in
  /// the box.
  func testDrafts() async {
    let one = kit.turn.campaign()
    let two = kit.turn.campaign()
    two.created = .distantFuture
    kit.desk().turn(of: one).draft = "Hi"
    let desk = kit.desk()
    let play = desk.turn(of: one)
    XCTAssertEqual(play.draft, "Hi")
    XCTAssertEqual(
      desk.turn(of: two).draft, ""
    )
    kit.turn.store.failing = [1]
    play.send(
      with: kit.runner(LoopNarrator())
    )
    await play.work?.value
    XCTAssertEqual(play.draft, "Hi")
    XCTAssertNotNil(play.problem)
    desk.close(one)
    XCTAssertEqual(
      desk.turn(of: one).draft, ""
    )
  }

  /// An answer to the reviewer that couldn't
  /// be saved goes back in the box; one that
  /// was doesn't, whatever happens next.
  func testKeepsAnswer() async throws {
    for (failing, left) in [
      (Set([1]), "Bram"), (Set(), ""),
    ] {
      let game = kit.turn.campaign()
      try begin(game, question: "Who?")
      kit.turn.store.saves = 0
      kit.turn.store.failing = failing
      let play = kit.desk().turn(of: game)
      play.draft = "Bram"
      play.send(
        with: kit.runner(
          DropNarrator(9, then: kit.ending)
        )
      )
      await play.work?.value
      XCTAssertNotNil(play.problem)
      XCTAssertEqual(play.draft, left)
      let again = kit.desk().turn(of: game)
      XCTAssertEqual(again.draft, left)
      XCTAssertEqual(
        game.save?.pending?.answers,
        left.isEmpty ? ["Bram"] : []
      )
    }
  }

  /// A dropped turn's words go back in the
  /// box, but never over others.
  func testDiscard() throws {
    let game = kit.turn.campaign()
    let play = kit.desk().turn(of: game)
    let runner = kit.runner(LoopNarrator())
    for (typed, left) in [
      ("", "Wait"), ("Mine", "Mine"),
    ] {
      try begin(game)
      play.draft = typed
      play.discard(with: runner)
      XCTAssertNil(game.save?.pending)
      XCTAssertEqual(play.draft, left)
      XCTAssertNil(play.problem)
    }
    play.discard(with: runner)
    XCTAssertEqual(
      play.problem,
      TurnProblem(TurnError.noTurn)
    )
  }

  private func begin(
    _ game: Campaign,
    question: String? = nil
  ) throws {
    var save = try XCTUnwrap(game.save)
    save.pending = Pending(
      id: "t",
      start: save.revision,
      message: "Wait"
    )
    save.pending?.question = question
    game.keep(save)
  }

  /// Closed while it tried again, a turn
  /// still goes on, as does one that says
  /// what a stopped one did; one that keeps
  /// being cut off, in the end, waits.
  func testCutOffAgain() throws {
    let game = kit.turn.campaign()
    try begin(game)
    var save = try XCTUnwrap(game.save)
    save.note("URLError.-1005")
    XCTAssertTrue(save.isCutOff)
    for _ in 0..<Mishap.cuts {
      XCTAssertTrue(save.isCutOff)
      save.note(Mishap.cut)
    }
    XCTAssertFalse(save.isCutOff)
    save.pending = Pending(
      id: "new",
      start: save.revision,
      message: "Wait"
    )
    XCTAssertTrue(save.isCutOff)
    save.pending?.isHalted = true
    XCTAssertFalse(save.isCutOff)
  }

  /// A turn cut off as the app closed goes
  /// on by itself; one that stopped, or
  /// waits for an answer, waits.
  func testReopens() async throws {
    let game = kit.turn.campaign()
    let play = kit.desk().turn(of: game)
    let down = kit.runner(
      DropNarrator(
        9, then: kit.ending
      )
    )
    play.reopen(with: down)
    XCTAssertFalse(play.isBusy)
    try begin(game, question: "Which?")
    play.reopen(with: down)
    XCTAssertFalse(play.isBusy)
    try begin(game)
    play.reopen(with: down)
    XCTAssertTrue(play.isBusy)
    await play.work?.value
    XCTAssertEqual(
      game.save?.mishaps.first?.code,
      Mishap.cut
    )
    XCTAssertNotNil(
      game.save?.mishaps.first?.date
    )
    play.reopen(with: down)
    XCTAssertFalse(play.isBusy)
    let save = try XCTUnwrap(game.save)
    let left = try XCTUnwrap(save.pending)
    XCTAssertTrue(left.isHalted)
    // Finishing it is the player's to ask.
    play.resume(
      with: kit.runner(
        ScriptNarrator([kit.ending])
      )
    )
    await play.work?.value
    XCTAssertEqual(game.save?.log.count, 1)
  }

  /// What the screens say the turn waits
  /// for.
  func testSteps() throws {
    let game = kit.turn.campaign()
    let play = kit.desk(
      pose: Desk.Pose(
        isBusy: true, problem: .signedOut
      )
    )
    .turn(of: game)
    XCTAssertTrue(play.isBusy)
    XCTAssertEqual(play.problem, .signedOut)
    XCTAssertEqual(
      play.note, "Getting ready…"
    )
    try begin(game)
    XCTAssertEqual(
      play.note, "The narrator is writing…"
    )
    var save = try XCTUnwrap(game.save)
    save.pending?.draft = kit.turn.done
    game.keep(save)
    XCTAssertEqual(
      play.note, "Checking the turn…"
    )
  }
}
