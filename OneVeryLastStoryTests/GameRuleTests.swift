@testable import OneVeryLastStory
import XCTest

/// What the app refuses of a game, and when
/// people have had enough.
@MainActor
final class GameRuleTests: XCTestCase {
  private let kit = GameKit()

  private typealias Kit = GameKit

  private func check(
    _ steps: [Step],
    _ why: String,
    on save: Save? = nil,
    line: UInt = #line
  ) async throws {
    let note = try await kit.refusal(
      steps, on: save ?? kit.save()
    )
    XCTAssertTrue(
      note.hasPrefix("`game`: " + why),
      note,
      line: line
    )
  }

  /// Nobody puts in what they don't have.
  func testStakes() async throws {
    var table = Kit.lots
    table.stakes[1].count = 5
    try await check(
      [Kit.set(table)],
      "Hobb has 4 Gold to put in"
        .replacingOccurrences(
          of: "Gold", with: Kit.gold
        )
    )
    table.stakes = [
      Stake(what: "crown", count: 1),
    ]
    try await check(
      [Kit.set(table)],
      "the character has 0 crown"
    )
    table.stakes = [
      Stake(
        who: "Bram", what: "x", count: 1
      ),
    ]
    try await check(
      [Kit.set(table)], "Bram isn't playing"
    )
  }

  /// A thing put in twice counts once, as it
  /// was last said.
  func testTwice() async throws {
    var table = Kit.lots
    table.stakes += [
      Stake(what: Kit.gold, count: 3),
      Stake(what: Kit.gold),
    ]
    let next = try await kit.play(
      [Kit.set(table)], on: kit.save()
    )
    XCTAssertEqual(
      next.games.table?.stakes
        .filter { $0.who == nil }
        .map(\.count),
      [3, nil]
    )
  }

  func testPlayers() async throws {
    var table = Kit.lots
    table.others = ["player"]
    try await check(
      [Kit.set(table)], "someone else has to"
    )
    var save = try kit.save()
    save.others[1].layers[0].now = 0
    try await check(
      [Kit.set(Kit.lots)],
      "Hobb can't play now",
      on: save
    )
  }

  func testSettling() async throws {
    try await check(
      [Kit.settle()], "none is set"
    )
    var table = Kit.lots
    table.isChance = false
    try await check(
      [Kit.set(table), Kit.settle()],
      "say who won"
    )
    try await check(
      [
        Kit.set(table),
        Kit.settle(.other("Bram")),
      ],
      "Bram isn't playing"
    )
    try await check(
      [
        Kit.set(table),
        .stage(
          action: "go",
          effects: [.leave("Hobb")]
        ),
        Kit.settle(.hero),
      ],
      "Hobb can't play now: `stop` it"
    )
  }

  /// What's gone by the time it's settled
  /// can't be taken.
  func testSpent() throws {
    var save = try kit.save()
    var table = Kit.lots
    table.stakes[0] = Stake(
      what: Kit.gold, count: 9
    )
    table.stakes[1].who = "Hobb"
    XCTAssertEqual(
      save.payout(
        of: table, to: .other("Hobb")
      )
      .first,
      .use(item: Kit.gold, count: 5)
    )
    save.others[1].items = []
    XCTAssertEqual(
      save.payout(of: table, to: .hero), []
    )
  }

  /// Three games, or two that cost them
  /// something, are enough for half a day.
  func testEnough() throws {
    var save = try kit.save()
    let clock = save.upkeep.clock
    func past(
      _ count: Int,
      lost: Bool
    ) -> [Games.Bout] {
      (0..<count).map { _ in
        Games.Bout(
          who: "hobb",
          clock: clock,
          isLoss: lost
        )
      }
    }
    for (count, lost, done) in [
      (1, true, false), (2, true, true),
      (2, false, false), (3, false, true),
    ] {
      save.games.past = past(
        count, lost: lost
      )
      XCTAssertEqual(
        save.games.isDone(
          "Hobb", at: clock
        ),
        done
      )
      XCTAssertFalse(
        save.games.isDone(
          "Hobb", at: clock + Games.rest
        )
      )
      XCTAssertFalse(
        save.games.isDone(
          "Bram", at: clock
        )
      )
    }
  }

  /// The narrator hears who has, and it
  /// passes.
  func testTired() async throws {
    var save = try kit.save()
    save.games.past = Array(
      repeating: Games.Bout(
        who: "hobb",
        clock: save.upkeep.clock,
        isLoss: true
      ),
      count: 2
    )
    try await check(
      [Kit.set(Kit.lots)],
      "Hobb has had enough",
      on: save
    )
    XCTAssertTrue(
      ChatGPT.games(save).hasSuffix(
        "Had enough of games for now: Hobb"
      )
    )
    save.upkeep.clock += Games.rest
    save.tidy()
    XCTAssertEqual(save.games.past, [])
  }

  /// A game goes when someone leaves, or
  /// when no one finishes it.
  func testTidy() throws {
    var save = try kit.save()
    var table = Kit.riddle
    table.since = save.revision
    save.games.table = table
    save.tidy()
    XCTAssertNotNil(save.games.table)
    var late = save
    late.revision += Table.long
    late.tidy()
    XCTAssertNil(late.games.table)
    var left = try save.applying([
      .leave("Hobb"),
    ])
    left.tidy()
    XCTAssertNil(left.games.table)
  }

  /// A save from before has none, and one
  /// with a game keeps it.
  func testSaved() throws {
    var save = try kit.save()
    save.games.table = Kit.riddle
    save.games.past = [
      Games.Bout(
        who: "hobb", clock: 1, isLoss: true
      ),
    ]
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
    var old = try XCTUnwrap(
      JSONSerialization.jsonObject(
        with: data
      ) as? [String: Any]
    )
    old["games"] = nil
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self,
        from: JSONSerialization.data(
          withJSONObject: old
        )
      )
      .games,
      Games()
    )
  }
}
