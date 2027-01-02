@testable import OneVeryLastStory
import XCTest

/// A turn whose connection fails, or that
/// goes silent, is tried again by itself.
@MainActor
final class RetryTests: XCTestCase {
  private let kit = DeskKit()

  /// A lost connection is tried again, twice
  /// at most, each try with time of its own
  /// in the background.
  func testTriesAgain() async {
    var held = 0
    var freed = 0
    let desk = kit.desk {
      held += 1
      return { freed += 1 }
    }
    for (drops, turns) in [(2, 1), (3, 0)] {
      held = 0
      freed = 0
      let game = kit.turn.campaign()
      let play = desk.turn(of: game)
      play.draft = "Wait"
      play.send(
        with: kit.runner(
          DropNarrator(
            drops, then: kit.ending
          )
        )
      )
      await play.work?.value
      XCTAssertEqual(
        game.save?.log.count, turns
      )
      XCTAssertEqual(
        play.problem == nil, turns == 1
      )
      XCTAssertEqual(play.tries, 2)
      XCTAssertEqual([held, freed], [3, 3])
      XCTAssertEqual(
        game.save?.stops, drops
      )
    }
  }

  /// No Wi-Fi, or an answer that stopped
  /// short, is tried again; a limit or a
  /// sign-in isn't.
  func testWhatIsLost() async {
    let errors: [(any Error, Int)] = [
      (URLError(.notConnectedToInternet), 1),
      (ChatGPTError.cutOff, 1),
      (ChatGPTError.usageLimit, 0),
      (ChatGPTError.signedOut, 0),
    ]
    for (error, turns) in errors {
      let game = kit.turn.campaign()
      let play = kit.desk().turn(of: game)
      play.draft = "Wait"
      play.send(
        with: kit.runner(
          DropNarrator(
            1, then: kit.ending, by: error
          )
        )
      )
      await play.work?.value
      XCTAssertEqual(
        game.save?.log.count, turns
      )
      XCTAssertEqual(play.tries, turns)
    }
  }

  /// Offline, the next try waits for the
  /// connection, but not for ever.
  func testWaitsForConnection() async {
    let gate = Gate()
    for isBack in [true, false] {
      let desk = kit.desk(
        online: {
          if isBack {
            await gate.pass()
          } else {
            try? await Task.sleep(
              for: .seconds(600)
            )
          }
        },
        patience: Patience(
          tick: .milliseconds(20),
          ticks: isBack ? 9999 : 10
        )
      )
      let game = kit.turn.campaign()
      let play = desk.turn(of: game)
      play.draft = "Wait"
      play.send(
        with: kit.runner(
          DropNarrator(1, then: kit.ending)
        )
      )
      if isBack {
        await gate.reached()
        XCTAssertEqual(play.step, .retrying)
        XCTAssertEqual(play.tries, 0)
        await gate.open()
      }
      await play.work?.value
      XCTAssertEqual(play.tries, 1)
      XCTAssertEqual(
        game.save?.log.count, 1
      )
    }
  }

  /// With the app away, the next try waits
  /// until it's back.
  func testWaitsForReturn() async {
    let presence = Presence()
    let desk = kit.desk(presence)
    let game = kit.turn.campaign()
    let play = desk.turn(of: game)
    presence.leave()
    play.draft = "Wait"
    play.send(
      with: kit.runner(
        DropNarrator(
          1, then: kit.ending
        )
      )
    )
    while play.step != .retrying {
      await Task.yield()
    }
    XCTAssertEqual(
      play.note,
      "The connection was lost. Trying "
        + "again…"
    )
    XCTAssertEqual(play.tries, 0)
    presence.arrive()
    await play.work?.value
    XCTAssertEqual(game.save?.log.count, 1)
  }

  /// Words as they come count as heard.
  func testHears() async {
    let gate = Gate()
    let desk = kit.desk(
      patience: Patience(
        tick: .milliseconds(20),
        ticks: 9999
      )
    )
    let game = kit.turn.campaign()
    let play = desk.turn(of: game)
    play.draft = "Wait"
    play.send(
      with: kit.runner(
        GateNarrator(
          step: kit.ending, gate: gate
        )
      )
    )
    await gate.reached()
    try? await Task.sleep(
      for: .milliseconds(200)
    )
    let before = play.heard
    play.telling.write("Rain")
    while play.heard == before {
      await Task.yield()
    }
    XCTAssertTrue(play.isBusy)
    await gate.open()
    await play.work?.value
  }

  /// Nothing heard for too long: the try is
  /// given up on, and made again.
  func testStalls() async {
    let desk = kit.desk(
      patience: Patience(
        tick: .milliseconds(20), ticks: 3
      )
    )
    let game = kit.turn.campaign()
    let play = desk.turn(of: game)
    play.draft = "Wait"
    play.send(
      with: kit.runner(MuteNarrator())
    )
    await play.work?.value
    XCTAssertEqual(
      game.save?.mishaps.map(\.code),
      Array(
        repeating: Diagnosis.stalled,
        count: 3
      )
    )
    XCTAssertEqual(
      play.problem?.isLost, true
    )
  }
}

/// Never says a word.
private struct MuteNarrator: Narrator {
  func next(
    _: TurnContext
  ) async throws -> Step {
    try await Task.sleep(for: .seconds(600))
    throw TurnError.endless
  }
}
