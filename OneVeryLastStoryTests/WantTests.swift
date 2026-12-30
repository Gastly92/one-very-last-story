@testable import OneVeryLastStory
import XCTest

/// Needs the story adds or changes, what the
/// ledger refuses of them, and how pools
/// come back by the clock.
final class WantTests: XCTestCase {
  /// A change the ledger refuses, and why.
  private struct Refusal {
    let save: Save
    let effect: Effect
    let error: LedgerError
  }

  private static func want(
    _ name: String,
    _ lasts: Int
  ) -> Effect {
    .need(Want(name: name, lasts: lasts))
  }

  /// A character a little hungry, with a
  /// pool.
  private var save: Save {
    var start = Save.start()
    start.upkeep.needs = [
      Need(
        name: "Hunger",
        lasts: 480,
        words: [
          "Fed", "Peckish", "Starving",
        ],
        weighs: ["mana", "NIMBLE"],
        since: 480
      ),
    ]
    start.pools = [
      Pool(name: "Mana", now: 5, full: 5),
    ]
    return start
  }

  /// A new need, and a change to one, which
  /// keeps what's left out and how far
  /// along it was.
  func testWants() throws {
    let start = save
    let changed = try start.applying([
      .need(
        Want(
          name: "HUNGER",
          lasts: 960,
          low: "Famished"
        )
      ),
    ])
    XCTAssertEqual(
      changed.needs,
      [
        Need(
          name: "Hunger",
          lasts: 960,
          words: [
            "Fed", "Famished", "Starving",
          ],
          weighs: ["mana", "NIMBLE"],
          since: 960
        ),
      ]
    )
    let more = try start.applying([
      .need(
        Want(
          name: " Thirst ",
          lasts: 1,
          weighs: ["", "Focus"]
        )
      ),
    ])
    XCTAssertEqual(
      more.needs.last,
      Need(
        name: "Thirst",
        lasts: 60,
        words: ["Fine", "Low", "Critical"],
        weighs: ["Focus"]
      )
    )
  }

  /// What the ledger refuses: a need with no
  /// name or no time, one too many, and one
  /// that shares a pool's name (or the other
  /// way round).
  func testRefusedWants() throws {
    var full = save
    for name in ["Sleep", "Air", "Oil"] {
      full = try full.applying(
        [.need(Want(name: name, lasts: 90))]
      )
    }
    let cases: [Refusal] = [
      Refusal(
        save: full,
        effect: Self.want(" ", 60),
        error: .missing(" ")
      ),
      Refusal(
        save: save,
        effect: Self.want("Air", 0),
        error: .missing("Air")
      ),
      Refusal(
        save: full,
        effect: Self.want("Sun", 60),
        error: .tooMany("Sun")
      ),
      Refusal(
        save: save,
        effect: Self.want("mana", 60),
        error: .tooMany("mana")
      ),
      Refusal(
        save: save,
        effect: .power(
          .grow(pool: "Hunger", amount: 1)
        ),
        error: .tooMany("Hunger")
      ),
    ]
    for refusal in cases {
      XCTAssertThrowsError(
        try refusal.save
          .applying([refusal.effect])
      ) {
        XCTAssertEqual(
          $0 as? LedgerError,
          refusal.error
        )
      }
    }
  }

  /// What a pool's way back keeps, and when
  /// the clock brings it round.
  func testRefill() {
    XCTAssertNil(
      Refill(
        how: " ",
        need: "",
        every: 0,
        first: 0
      )
      .kept
    )
    XCTAssertEqual(
      Refill(how: "", need: "Sleep").kept,
      Refill(how: "Sleep", need: "Sleep")
    )
    XCTAssertEqual(
      Refill(
        how: "at sunrise",
        every: 1440,
        first: -5
      )
      .kept,
      Refill(
        how: "at sunrise",
        every: 1440,
        first: 0
      )
    )
    let dawn = Refill(
      how: "at sunrise",
      every: 1440,
      first: 360
    )
    let cases = [
      (0, 359, false), (0, 360, true),
      (360, 1799, false), (1700, 1800, true),
    ]
    for (start, end, expected) in cases {
      XCTAssertEqual(
        dawn.comes(after: start, by: end),
        expected
      )
    }
    XCTAssertFalse(
      Refill(how: "at a shrine")
        .comes(after: 0, by: 9999)
    )
    XCTAssertTrue(
      Refill(how: "daily", every: 1440)
        .comes(after: 0, by: 1440)
    )
  }
}
