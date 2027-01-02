@testable import OneVeryLastStory
import XCTest

/// Someone searched after they gave some of
/// what they hide: what they gave isn't on
/// them any more.
@MainActor
final class PaidSearchTests: XCTestCase {
  private let kit = PaidKit()
  private let search = SearchKit()

  /// A turn in which Payer, who hides thirty
  /// gold, gives `count`, then is searched
  /// well, and `rest` happens.
  private func play(
    _ count: Int,
    then rest: [Step] = [],
    read: [Effect] = [],
    fixes: [Correction] = []
  ) async throws -> Save {
    var save = try kit.ready()
    save.others[1].secrets.removeFirst()
    save.others[1].layers = [
      Layer("Orders", 5),
    ]
    let game = TurnKit().campaign()
    game.keep(save)
    let gift = Effect.add(
      item: "gold", count: count
    )
    let readings = [read, read].map {
      Review.changes(
        fixes.isEmpty ? [gift] + $0 : $0,
        evidence: ""
      )
    }
    return try await search.play(
      [
        .stage(
          action: "pay",
          effects: [gift],
          paid: [kit.gold(count)]
        ),
        search.frisk("payer"),
      ] + rest,
      in: game,
      ScriptReviewer(readings),
      [20],
      fixes: fixes
    )
  }

  /// How much gold Payer shows, and hides.
  private func gold(
    _ save: Save
  ) -> [Int] {
    let payer = save.others[1]
    let hidden = payer.secrets.map(\.stack)
    return [payer.items, hidden].map {
      $0.first { $0.item == "gold" }?
        .count ?? 0
    }
  }

  /// All of it given: the search finds only
  /// the key, and no gold is left on them.
  func testAllGiven() async throws {
    let save = try await play(30)
    XCTAssertEqual(gold(save), [0, 0])
    let found = save.log.last?.rolls.last?
      .search?.found
    XCTAssertEqual(
      found?.map(\.item), ["key"]
    )
  }

  /// Some of it given: the search finds the
  /// rest, and only that can be taken.
  func testSomeGiven() async throws {
    let taken: [Effect] = [
      .ally(
        "Payer",
        .use(item: "gold", count: 18)
      ),
      .add(item: "gold", count: 18),
    ]
    let found = try await play(12)
    XCTAssertEqual(gold(found), [18, 0])
    let sweep = found.log.last?.rolls.last?
      .search?.found
    XCTAssertEqual(
      sweep?.map(\.count), [18, 1]
    )
    let all = try await play(
      12,
      then: [
        .stage(
          action: "all",
          effects: [
            .ally(
              "Payer",
              .use(item: "gold", count: 30)
            ),
          ]
        ),
        .stage(
          action: "take", effects: taken
        ),
      ],
      read: taken
    )
    XCTAssertEqual(gold(all), [0, 0])
    XCTAssertEqual(
      all.gold, found.gold + 18
    )
  }

  /// The gift taken back by the correction:
  /// what was held back from the search is
  /// still theirs, hidden.
  func testTakenBack() async throws {
    let save = try await play(
      12,
      fixes: [
        Correction(
          effects: [], text: ["Done."]
        ),
      ]
    )
    XCTAssertEqual(gold(save), [18, 12])
  }
}
