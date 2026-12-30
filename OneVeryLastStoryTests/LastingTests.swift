@testable import OneVeryLastStory
import XCTest

/// Lasting harm in the ledger and in saves.
@MainActor
final class LastingTests: XCTestCase {
  private let harm = HarmKit()

  /// The character, chilled for 5 minutes.
  private var chilled: Save {
    var save = harm.save
    save.conditions = [harm.chill]
    save.conditions[0].worn = 5
    return save
  }

  /// However long a turn takes, it's rolled
  /// a few times at most.
  func testNeverUnseen() {
    let due = harm.chill.due(after: .max)
    XCTAssertEqual(
      due.rolls, Condition.rolls
    )
    XCTAssertEqual(
      harm.chill.due(after: -5).rolls, 0
    )
  }

  /// The ledger's rules: one entry a name,
  /// whose clock runs on, with bounds.
  func testLedger() throws {
    let worse = Condition(
      name: " CHILL ",
      die: 7,
      every: 0,
      ends: "a fire"
    )
    let save = try chilled.applying(
      [.afflict(worse)]
    )
    XCTAssertEqual(
      save.conditions,
      [
        Condition(
          name: "CHILL",
          die: 6,
          every: 1,
          ends: "a fire",
          worn: 5
        ),
      ]
    )
    let blank = Condition(
      name: " ", die: 4, every: 1, ends: ""
    )
    XCTAssertThrowsError(
      try save.applying([.afflict(blank)])
    )
    XCTAssertThrowsError(
      try save.applying([.relieve("Fever")])
    )
    var full = harm.save
    full.conditions = (0..<Condition.most)
      .map {
        Condition(
          name: "\($0)",
          die: 4,
          every: 9,
          ends: ""
        )
      }
    XCTAssertThrowsError(
      try full.applying(
        [.afflict(harm.chill)]
      )
    ) {
      XCTAssertEqual(
        $0 as? LedgerError, .tooMany("Chill")
      )
    }
  }

  /// A save keeps it, an unfinished turn
  /// its harm, and one from before 0.9.0
  /// has neither.
  func testSaved() throws {
    var save = chilled
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.minutes = 4
    pending.guarded = harm.met(
      by: "Mail", .die(4)
    )
    pending.toll = Toll(
      outcome: .agreed,
      hits: [Hit(what: "x", dice: [2])],
      effects: [
        .afflict(harm.chill),
        .relieve("Chill"),
      ],
      worn: ["Chill": 2],
      fate: Fate(isFinal: true, reason: "")
    )
    save.pending = pending
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
  }
}
