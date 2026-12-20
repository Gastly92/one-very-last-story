@testable import OneVeryLastStory
import XCTest

final class LedgerTests: XCTestCase {
  private let start = Save.start()

  private func items(
    _ save: Save
  ) -> [String] {
    save.items.map(\.item)
  }

  func testGold() throws {
    let more = try start.applying([
      .gainGold(3), .spendGold(8),
    ])
    XCTAssertEqual(more.gold, 0)
    XCTAssertThrowsError(
      try start.applying([.spendGold(6)])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .missing("gold")
      )
    }
  }

  /// More of an item than can be counted
  /// is refused, not a crash; health never
  /// overflows either.
  func testHugeAmounts() throws {
    XCTAssertThrowsError(
      try start.applying([
        .add(item: "rope", count: 1),
        .add(item: "rope", count: .max),
      ])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .tooMany("rope")
      )
    }
    let hurt = try start.applying([
      .hurt(.max),
    ])
    XCTAssertEqual(hurt.health, 0)
    let healed = try hurt.applying([
      .heal(.max),
    ])
    XCTAssertEqual(
      healed.health, start.maxHealth
    )
  }

  func testQuantitiesMustBePositive() {
    let bad: [Effect] = [
      .gainGold(0), .spendGold(-1),
      .add(item: "rope", count: 0),
      .use(item: "dagger", count: -2),
      .hurt(0), .heal(-1),
    ]
    for effect in bad {
      XCTAssertThrowsError(
        try start.applying([effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, .notPositive
        )
      }
    }
  }

  func testItems() throws {
    let added = try start.applying([
      .add(item: "rope", count: 1),
      .add(item: "dagger", count: 2),
    ])
    XCTAssertEqual(
      items(added),
      [
        "gold", "lantern", "lockpicks",
        "dagger", "rope",
      ]
    )
    XCTAssertEqual(added.items[3].count, 3)
    let used = try start.applying([
      .use(item: "lockpicks", count: 1),
      .use(item: "lantern", count: 1),
    ])
    XCTAssertEqual(
      items(used),
      ["gold", "lockpicks", "dagger"]
    )
    XCTAssertEqual(used.items[1].count, 1)
  }

  func testMissingItems() {
    let tries: [Effect] = [
      .use(item: "arrow", count: 1),
      .use(item: "dagger", count: 2),
    ]
    let names = ["arrow", "dagger"]
    for (effect, name) in zip(tries, names) {
      XCTAssertThrowsError(
        try start.applying([effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError, .missing(name)
        )
      }
    }
  }

  func testHealthStaysInRange() throws {
    let hurt = try start.applying(
      [.hurt(20)]
    )
    XCTAssertEqual(hurt.health, 0)
    let healed = try hurt.applying([
      .heal(4), .heal(20),
    ])
    XCTAssertEqual(healed.health, 10)
  }

  /// A batch is applied whole or not at all.
  func testBatchIsAllOrNothing() {
    var save = start
    XCTAssertThrowsError(
      save = try start.applying([
        .gainGold(5),
        .use(item: "arrow", count: 1),
      ])
    )
    XCTAssertEqual(save, start)
  }
}
