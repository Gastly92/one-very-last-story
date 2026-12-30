@testable import OneVeryLastStory
import XCTest

/// The app's sums for needs and pools: how
/// time wears a need down, what meets it,
/// what it weighs on, and how pools come
/// back.
final class NeedTests: XCTestCase {
  private let hunger = Need(
    name: "Hunger",
    lasts: 480,
    words: ["Fed", "Peckish", "Starving"],
    weighs: ["mana", "NIMBLE"]
  )

  private func hungry(
    _ since: Int
  ) -> Need {
    var need = hunger
    need.since = since
    return need
  }

  /// A character `since` minutes hungry,
  /// with a pool and two skills.
  private func save(_ since: Int) -> Save {
    var save = Save.start()
    save.upkeep.needs = [hungry(since)]
    save.pools = [
      Pool(name: "Mana", now: 5, full: 5),
      Pool(name: "Focus", now: 1, full: 4),
    ]
    save.traits = [
      Trait(
        name: "Nimble",
        kind: .skill,
        note: "",
        bonus: 4
      ),
      Trait(
        name: "Cook", kind: .skill, note: ""
      ),
    ]
    return save
  }

  /// One stage down a turn at most, however
  /// long it took.
  func testPasses() {
    let cases = [
      (0, 479, 479), (0, 480, 480),
      (400, 2000, 960), (960, 2000, 1440),
      (1440, 60, 1440),
    ]
    for (since, minutes, expected) in cases {
      var need = hungry(since)
      need.pass(minutes)
      XCTAssertEqual(need.since, expected)
    }
    XCTAssertEqual(
      [479, 480, 1439, 1440]
        .map { hungry($0).word },
      [
        "Fed", "Peckish", "Peckish",
        "Starving",
      ]
    )
  }

  /// Days in one turn: they ate as they
  /// went. Weeks: it starts met. One that
  /// lasts for longer than that still wears
  /// down.
  func testLongSpans() {
    var need = hungry(1440)
    need.worn = 5
    need.pass(Need.days)
    XCTAssertEqual(need.since, 240)
    XCTAssertEqual(need.worn, 0)
    need.pass(Need.weeks)
    XCTAssertEqual(need.since, 0)
    var charge = hunger
    charge.lasts = 20_000
    charge.pass(Need.weeks)
    XCTAssertEqual(
      charge.since, Need.weeks
    )
  }

  /// Each point is a twentieth, never past
  /// whole.
  func testMeets() {
    let cases = [
      (1440, 1, 1368), (1440, 5, 1080),
      (1440, 20, 0), (100, 5, 0),
      (1440, 99, 0),
    ]
    for (since, points, expected) in cases {
      var need = hungry(since)
      need.worn = 9
      need.meet(points)
      XCTAssertEqual(need.since, expected)
      XCTAssertEqual(
        need.worn,
        need.stage == .fine ? 0 : 9
      )
    }
  }

  /// Low, a pool holds a quarter less and a
  /// strength loses 2; critical, half and
  /// 5. All back once it's met.
  func testWeighs() throws {
    let cases = [
      (0, "5 of 5", 4), (480, "4 of 4", 2),
      (1440, "3 of 3", -1),
    ]
    for (since, label, bonus) in cases {
      let save = save(since)
      XCTAssertEqual(
        save.weighed(save.pools[0]).label,
        label
      )
      XCTAssertEqual(
        save.weighed(save.traits[0]).bonus,
        bonus
      )
      XCTAssertEqual(
        save.weighed(save.pools[1]),
        save.pools[1]
      )
      XCTAssertEqual(
        save.weighed(save.traits[1]),
        save.traits[1]
      )
    }
    let low = save(480)
    XCTAssertEqual(
      low.strain(on: low.pools[0]),
      "Peckish: holds less for now"
    )
    XCTAssertEqual(
      low.strain(on: low.traits[0]),
      "Peckish: −2 for now"
    )
    XCTAssertNil(
      low.strain(on: low.traits[1])
    )
    XCTAssertNil(
      low.strain(on: low.pools[1])
    )
    let fed = try low.applying(
      [.restores("hunger", 20)]
    )
    XCTAssertEqual(
      fed.weighed(fed.pools[0]).label,
      "5 of 5"
    )
  }

  /// The heavier need counts, not both; a
  /// skill with no number still suffers.
  func testWorstCounts() {
    var tired = hungry(1440)
    tired.weighs = ["Nimble", "Cook"]
    var save = save(480)
    save.upkeep.needs.append(tired)
    XCTAssertEqual(
      save.weighed(save.traits[0]).bonus, -1
    )
    XCTAssertEqual(
      save.weighed(save.traits[1]).bonus, -5
    )
  }

  /// A weighed pool pays and refills only
  /// up to what it can hold now.
  func testWeighedPoolPays() throws {
    let low = save(480)
    XCTAssertThrowsError(
      try low.applying([
        .power(
          .spend(pool: "Mana", amount: 5)
        ),
      ])
    )
    let spent = try low.applying([
      .power(
        .spend(pool: "Mana", amount: 3)
      ),
    ])
    XCTAssertEqual(spent.pools[0].now, 1)
    XCTAssertEqual(
      try spent.applying(
        [.restores("Mana", 9)]
      )
      .pools[0].now,
      4
    )
    XCTAssertEqual(
      try low.applying(
        [.restores("Mana", 9)]
      )
      .pools[0].now,
      5
    )
  }
}

extension Effect {
  /// Restores the pool or need `name`.
  static func restores(
    _ name: String,
    _ amount: Int
  ) -> Self {
    .power(
      .restore(pool: name, amount: amount)
    )
  }
}
