@testable import OneVeryLastStory
import XCTest

/// An amount the ledger refuses is refused
/// after a search too, in a change and in a
/// roll's cost, however small it is.
@MainActor
final class LootCountTests: XCTestCase {
  private let kit = SearchKit()
  private let owner = "Stair guard"
  private let key = "brass key"

  func testAdd() async throws {
    try await refused {
      .add(item: self.key, count: $0)
    }
  }

  func testUse() async throws {
    try await refused {
      .use(item: "rope", count: $0)
    }
  }

  func testTheirs() async throws {
    try await refused {
      .ally(
        self.owner,
        .use(item: self.key, count: $0)
      )
    }
    try await refused {
      .ally(
        self.owner,
        .add(item: self.key, count: $0)
      )
    }
  }

  private func refused(
    _ make: (Int) -> Effect
  ) async throws {
    for count in [Int.min, -1, 0] {
      let bad = make(count)
      let run = Request(
        action: "run",
        label: "Run",
        target: 5,
        cost: [bad]
      )
      let save = try await kit.play(
        [
          kit.frisk(owner),
          .stage(
            action: "a", effects: [bad]
          ),
          .roll(run),
        ],
        in: kit.fight.harm
          .campaign(kit.save),
        FightTable(),
        [15]
      )
      XCTAssertEqual(
        save.log[0].rolls.count, 1
      )
      XCTAssertEqual(
        save.items, kit.save.items
      )
      XCTAssertEqual(
        save.others[1].items.last,
        SearchKit.key.stack
      )
    }
  }
}
