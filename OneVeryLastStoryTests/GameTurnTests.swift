@testable import OneVeryLastStory
import XCTest

/// Games played through a turn: what's put
/// in, the draw, and what changes hands.
@MainActor
final class GameTurnTests: XCTestCase {
  private let kit = GameKit()

  private typealias Kit = GameKit

  /// Set and played at once, as the player
  /// said so: the higher number takes what
  /// the other put in, and no more.
  func testDraw() async throws {
    let save = try kit.save()
    for (die, mine, theirs, line) in [
      ([9, 3], 7, 2, "won Gold ×2"),
      ([3, 9], 3, 6, "lost Gold ×2"),
    ] {
      let next = try await kit.play(
        [Kit.set(Kit.lots), Kit.settle()],
        on: save,
        die
      )
      XCTAssertEqual(Kit.count(next), mine)
      XCTAssertEqual(
        Kit.count(next, of: "Hobb"), theirs
      )
      let roll = try XCTUnwrap(
        next.log.last?.rolls.first
      )
      XCTAssertEqual(
        roll.passed, mine > 5
      )
      XCTAssertEqual(roll.result, die[0])
      XCTAssertTrue(
        roll.summary.hasPrefix("Lots: You ")
      )
      XCTAssertTrue(
        roll.summary.hasSuffix(line),
        roll.summary
      )
      XCTAssertEqual(
        next.rolls.first?.card.detail,
        roll.game.map(roll.noted)
      )
      XCTAssertNil(next.games.table)
      XCTAssertEqual(
        next.games.past.map(\.isLoss),
        [mine > 5]
      )
    }
  }

  /// No two draw the same number: each is
  /// taken from those left.
  func testLots() async throws {
    var table = Kit.lots
    table.others = ["Hobb", "Bram", "hobb"]
    table.stakes = []
    let next = try await kit.play(
      [Kit.set(table), Kit.settle()],
      on: kit.save(),
      [5, 5, 5]
    )
    let roll = try XCTUnwrap(
      next.log.last?.rolls.first
    )
    XCTAssertEqual(roll.result, 5)
    XCTAssertEqual(
      roll.game?.others.map(\.number), [6, 7]
    )
    XCTAssertEqual(
      roll.game?.winner(against: 5),
      .other("Bram")
    )
    XCTAssertEqual(
      roll.summary,
      """
      Lots: You drew 5, Hobb 6, Bram 7: you \
      lost
      """
    )
    XCTAssertEqual(Kit.count(next), 5)
    let won = try await kit.play(
      [Kit.set(table), Kit.settle()],
      on: kit.save(),
      [20, 1, 1]
    )
    XCTAssertEqual(
      won.log.last?.rolls.first?.summary,
      """
      Lots: You drew 20, Hobb 1, Bram 2: \
      you won
      """
    )
  }

  /// The player hears the stake before it's
  /// played, and can leave it.
  func testOffer() async throws {
    var table = Kit.lots
    table.isAgreed = false
    let save = try kit.save()
    let why = try await kit.refusal(
      [Kit.set(table), Kit.settle()],
      on: save
    )
    XCTAssertTrue(
      why.contains("hasn't answered yet"),
      why
    )
    let set = try await kit.play(
      [Kit.set(table)], on: save
    )
    XCTAssertEqual(
      set.games.table?.stakes,
      [
        Stake(what: Kit.gold, count: 2),
        Stake(
          who: "Hobb",
          what: Kit.gold,
          count: 2
        ),
      ]
    )
    XCTAssertEqual(Kit.count(set), 5)
    let left = try await kit.play(
      [Kit.stop], on: set
    )
    XCTAssertNil(left.games.table)
    XCTAssertEqual(left.games.past, [])
    XCTAssertEqual(Kit.count(left), 5)
    let won = try await kit.play(
      [Kit.settle()], on: set, [20, 1]
    )
    XCTAssertEqual(Kit.count(won), 7)
  }

  /// What there is to guess is settled a
  /// turn before, and the narrator says who
  /// had it.
  func testRiddle() async throws {
    var table = Kit.riddle
    table.isAgreed = true
    let save = try kit.save()
    let why = try await kit.refusal(
      [Kit.set(table), Kit.settle(.hero)],
      on: save
    )
    XCTAssertTrue(
      why.contains("hasn't answered yet"),
      why
    )
    let set = try await kit.play(
      [Kit.set(table)], on: save
    )
    try await guess(
      .hero, 5, "Riddles: you won", on: set
    )
    try await guess(
      .other("HOBB"),
      4,
      "Riddles: Hobb won",
      on: set
    )
    try await guess(
      .nobody,
      5,
      "Riddles: no one won",
      on: set
    )
  }

  private func guess(
    _ winner: Victor,
    _ gold: Int,
    _ line: String,
    on set: Save
  ) async throws {
    let next = try await kit.play(
      [Kit.settle(winner)], on: set
    )
    XCTAssertEqual(Kit.count(next), gold)
    XCTAssertEqual(next.log.last?.rolls, [])
    let told = next.story.map(\.text)
    XCTAssertTrue(told.contains(line), line)
    XCTAssertFalse(
      told.joined().contains("echo")
    )
    XCTAssertEqual(
      next.games.past.map(\.isLoss),
      [winner == .hero]
    )
  }

  /// A favor is in the draw's line, and
  /// changes nothing by itself.
  func testFavor() async throws {
    var table = Kit.riddle
    table.isChance = true
    table.isAgreed = true
    table.answer = nil
    for (die, line) in [
      ([9, 1], "won a hot meal"),
      ([1, 9], "lost Gold"),
    ] {
      let next = try await kit.play(
        [Kit.set(table), Kit.settle()],
        on: kit.save(),
        die
      )
      XCTAssertEqual(
        next.log.last?.rolls.first?
          .summary.hasSuffix(line),
        true
      )
    }
  }
}
