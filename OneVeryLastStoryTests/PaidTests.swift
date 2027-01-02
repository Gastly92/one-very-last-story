@testable import OneVeryLastStory
import XCTest

/// A thing someone here had on them, once
/// it's the character's, isn't found there
/// again.
@MainActor
final class PaidTests: XCTestCase {
  private let kit = PaidKit()

  /// How many of each are still hidden once
  /// `paid` is settled.
  private func left(
    _ paid: [Payment]
  ) throws -> [[Int]] {
    var save = try kit.ready()
    save.settle(paid)
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    let sheets = save.others
      + [save.world.places[slot].spots[0]]
    return sheets.map {
      $0.secrets.map(\.stack.count)
    }
  }

  /// It comes off whoever paid, and off no
  /// one else; someone the app doesn't know
  /// takes it off no one.
  func testPaidOnce() throws {
    XCTAssertEqual(
      try left([
        kit.gold(30, from: "payer"),
      ]),
      [[30], [9, 1], [30]]
    )
    XCTAssertEqual(
      try left([kit.gold(12)]),
      [[30], [9, 18, 1], [30]]
    )
    XCTAssertEqual(
      try left([
        kit.gold(30, from: "Nobody"),
      ]),
      [[30], [9, 30, 1], [30]]
    )
  }

  /// What the payer spends of what's on
  /// their sheet, before or after, doesn't
  /// lessen what they gave.
  func testSpendsToo() throws {
    var save = try kit.ready()
    save.others[1].items = [
      Stack(item: "gold", count: 10),
    ]
    var turn = Pending(
      id: "t", start: 0, message: "Go"
    )
    turn.stages = [
      Stage(
        action: "pay",
        effects: [
          .add(item: "gold", count: 30),
        ]
      ),
      Stage(
        action: "spend",
        effects: [
          .ally(
            "Payer",
            .use(item: "gold", count: 10)
          ),
        ]
      ),
    ]
    turn.paid = [kit.gold(30)]
    let payer = try save.played(turn)
      .others[1]
    XCTAssertTrue(payer.items.isEmpty)
    XCTAssertEqual(
      payer.secrets.map(\.stack.count),
      [9, 1]
    )
  }
}
