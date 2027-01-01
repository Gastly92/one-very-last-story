@testable import OneVeryLastStory
import XCTest

/// What a game can't do to the story: change
/// once it's set, or leave a turn that can't
/// go on.
@MainActor
final class GameHoldTests: XCTestCase {
  private let kit = GameKit()

  private typealias Kit = GameKit

  /// A game that's set stays as it was,
  /// answer and stakes: the player may have
  /// guessed by now.
  func testKept() async throws {
    let set = try await kit.play(
      [Kit.set(Kit.riddle)], on: kit.save()
    )
    var other = Kit.riddle
    other.answer = "a shadow"
    for table in [other, Kit.lots] {
      let next = try await kit.play(
        [Kit.set(table, "b")],
        on: set,
        patience: 3
      )
      XCTAssertEqual(
        next.games.table, set.games.table
      )
      XCTAssertEqual(
        next.log.last?.mark?.notes?.first?
          .hasPrefix(
            "`game`: Riddles is set already"
          ),
        true
      )
    }
    let fresh = try await kit.play(
      [Kit.stop, Kit.set(other, "b")],
      on: set
    )
    XCTAssertEqual(
      fresh.games.table?.answer, "a shadow"
    )
  }

  /// A winner gets no more than they can
  /// hold, and the story goes on.
  func testFull() async throws {
    var save = try kit.save()
    save.items[0].count = .max - 3
    save.party[0].items = [
      Stack(.gold, count: 9),
    ]
    var table = Kit.lots
    table.others.append("Bram")
    table.stakes.append(
      Stake(
        who: "Bram", what: Kit.gold, count: 2
      )
    )
    let next = try await kit.play(
      [Kit.set(table), Kit.settle()],
      on: save,
      [20, 1, 1]
    )
    XCTAssertNil(next.pending)
    XCTAssertEqual(Kit.count(next), .max)
    XCTAssertEqual(
      Kit.count(next, of: "Hobb"), 2
    )
    XCTAssertEqual(
      Kit.count(next, of: "Bram"), 8
    )
    let again = try await kit.play(
      [Kit.set(Kit.lots), Kit.settle()],
      on: next,
      [20, 1]
    )
    XCTAssertEqual(Kit.count(again), .max)
    XCTAssertEqual(
      again.log.last?.rolls.first?.summary
        .hasSuffix("you won"),
      true
    )
  }
}
