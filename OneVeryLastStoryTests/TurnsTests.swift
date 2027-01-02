@testable import OneVeryLastStory
import XCTest

/// The Turns screen: its counts of how
/// the turns' reviews went, its rows, and
/// the flag for a turn that's wrong.
@MainActor
final class TurnsTests: XCTestCase {
  private func waited(
    _ telling: Double,
    _ reviewing: Double
  ) -> Wait {
    Wait(
      telling: telling, reviewing: reviewing
    )
  }

  private func entry(
    _ id: String,
    _ outcome: Mark.Outcome?,
    _ wait: Wait = Wait(),
    asked: Int = 0,
    refused: Int = 0
  ) -> Entry {
    Entry(
      id: id,
      message: "Go",
      rolls: [],
      text: [],
      effects: [],
      mark: outcome.map {
        Mark(
          outcome: $0,
          questions: asked,
          refused: refused,
          waited: wait
        )
      }
    )
  }

  /// Four turns: agreed, corrected, kept
  /// by the judge, and one from before
  /// marks.
  private func played() -> Save {
    var save = Save.start()
    save.log = [
      entry("a", .agreed, waited(8, 2)),
      entry(
        "b",
        .corrected,
        waited(10, 20),
        asked: 1,
        refused: 2
      ),
      entry("c", .narrator, waited(10, 10)),
      entry("d", nil),
    ]
    save.flagged = ["b"]
    return save
  }

  private var turn: Pending {
    Pending(
      id: "f", start: 0, message: "Wait"
    )
  }

  func testTally() {
    XCTAssertEqual(
      played().tally.map(\.value),
      [
        "2 of 3", "1", "1", "0", "0", "0",
        "0", "1", "2", "1", "0",
        "20 seconds", "10 seconds",
      ]
    )
    var more = played()
    more.log += [
      entry("e", .review),
      entry("f", .fallback),
      entry("g", .reread),
    ]
    XCTAssertEqual(
      more.tally.map(\.value).prefix(5),
      ["5 of 6", "1", "2", "1", "1"]
    )
    XCTAssertEqual(
      more.turnRows.prefix(2).map(\.notes),
      [
        [
          "Keeper disagreed; agreed on a "
            + "second look at the same turn",
          "Waited 0 seconds",
        ],
        [
          "Keeper disagreed; judge "
            + "couldn’t rule; narrator’s "
            + "changes kept",
          "Waited 0 seconds",
        ],
      ]
    )
    let none = Save.start().tally
    XCTAssertEqual(
      none.first?.value, "0 of 0"
    )
    XCTAssertEqual(
      none.last?.value, "0 seconds"
    )
    XCTAssertEqual(
      Set(none.map(\.id)).count, none.count
    )
  }

  func testRows() {
    var save = played()
    save.log.append(
      entry("e", .review, waited(1, 0))
    )
    let rows = save.turnRows
    XCTAssertEqual(
      rows.map(\.id),
      ["e", "d", "c", "b", "a"]
    )
    XCTAssertEqual(
      rows[0].title, "Turn 5: Go"
    )
    let kept = "Keeper disagreed; judge "
      + "kept the narrator’s changes"
    let took = "Keeper disagreed; judge "
      + "took the Keeper’s changes"
    let revised = "Keeper disagreed; "
      + "narrator revised the turn; "
      + "Keeper agreed"
    XCTAssertEqual(
      rows.map(\.notes),
      [
        [took, "Waited 1 second"],
        ["Played before turns were marked"],
        [kept, "Waited 20 seconds"],
        [revised, "Waited 30 seconds"],
        [
          "Keeper agreed",
          "Waited 10 seconds",
        ],
      ]
    )
  }

  /// The flag button says what a tap
  /// does, and is off while a turn is
  /// being played.
  func testFlagButton() {
    var save = played()
    let rows = save.turnRows
    XCTAssertEqual(
      rows.map(\.wrong),
      [false, false, true, false]
    )
    XCTAssertEqual(
      rows[2].flagTitle, "Remove flag"
    )
    XCTAssertEqual(
      rows[2].flagSymbol, "flag.fill"
    )
    XCTAssertEqual(
      rows[3].flagTitle, "Flag as wrong"
    )
    XCTAssertEqual(
      rows[3].flagSymbol, "flag"
    )
    XCTAssertTrue(rows[3].canFlag)
    save.pending = turn
    XCTAssertEqual(
      save.turnRows.map(\.canFlag),
      Array(repeating: false, count: 5)
    )
  }

  /// The unfinished turn comes first,
  /// with each step the app refused; a
  /// finished turn keeps its own.
  func testRefusals() {
    var save = played()
    var stuck = turn
    stuck.refused = ["`fly`: no such tool"]
    save.pending = stuck
    let row = save.turnRows[0]
    XCTAssertEqual(row.id, "f")
    XCTAssertEqual(
      row.title, "Unfinished turn: Wait"
    )
    XCTAssertEqual(
      row.notes,
      ["Refused: `fly`: no such tool"]
    )
    XCTAssertFalse(row.wrong)
    var done = entry("e", .agreed)
    done.mark = stuck.mark(.agreed)
    XCTAssertEqual(
      done.notes,
      [
        "Keeper agreed",
        "Waited 0 seconds",
        "Refused: `fly`: no such tool",
      ]
    )
  }

  /// A flag goes on and comes off, but
  /// not while a turn is being played;
  /// a save that can't be read has no
  /// turns to show.
  func testFlags() {
    let game = Campaign.sample(at: .now)
    game.keep(played())
    game.flag("a")
    XCTAssertEqual(
      game.save?.flagged, ["b", "a"]
    )
    XCTAssertEqual(
      game.tally.map(\.value)[8], "2"
    )
    game.flag("b")
    XCTAssertEqual(game.save?.flagged, ["a"])
    XCTAssertEqual(
      game.turnRows.map(\.wrong),
      [false, false, false, true]
    )
    var busy = played()
    busy.pending = turn
    game.keep(busy)
    game.flag("c")
    XCTAssertEqual(game.save?.flagged, ["b"])
    game.data = SeedData.unreadable
    game.flag("c")
    XCTAssertTrue(game.tally.isEmpty)
    XCTAssertTrue(game.turnRows.isEmpty)
  }

  /// A save from before 0.7.0 has no
  /// flags and no timed wait.
  func testOlderSave() throws {
    var new = played()
    new.pending = turn
    let json = try JSONEncoder().encode(new)
    let read = try JSONSerialization
      .jsonObject(with: json)
    var tree = try XCTUnwrap(
      read as? [String: Any]
    )
    var old = try XCTUnwrap(
      tree["pending"] as? [String: Any]
    )
    XCTAssertNotNil(
      old.removeValue(forKey: "waited")
    )
    XCTAssertNotNil(
      old.removeValue(forKey: "fixed")
    )
    tree["pending"] = old
    XCTAssertNotNil(
      tree.removeValue(forKey: "flagged")
    )
    let data = try JSONSerialization.data(
      withJSONObject: tree
    )
    let save = try JSONDecoder().decode(
      Save.self, from: data
    )
    XCTAssertEqual(save.flagged, [])
    XCTAssertEqual(
      save.pending?.waited, Wait()
    )
    XCTAssertEqual(
      save.pending?.fixed, false
    )
    XCTAssertEqual(save.log, new.log)
  }
}
