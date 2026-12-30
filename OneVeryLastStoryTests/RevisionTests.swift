@testable import OneVeryLastStory
import XCTest

/// What the narrator's correction changed
/// in a turn, as the Turns screen says it.
@MainActor
final class RevisionTests: XCTestCase {
  private let draft = Ending(
    text: ["You eat."],
    suggestions: ["Go"],
    scene: 0
  )

  /// A turn that gained a coin, drafted.
  private var turn: Pending {
    var eaten = Pending(
      id: "t", start: 0, message: "Eat"
    )
    eaten.stages = [
      Stage(
        action: "eat",
        effects: [.gainGold(1)]
      ),
    ]
    eaten.draft = draft
    eaten.corrected = true
    return eaten
  }

  /// `turn` after a correction that set
  /// its changes, text and summary.
  private func revised(
    _ effects: [Effect] = [.gainGold(1)],
    text: [String] = ["You eat."],
    gist: String? = nil,
    used: Bool = true
  ) -> Pending {
    var next = turn
    next.stages = [
      Stage(action: "eat", effects: effects),
    ]
    next.draft = Ending(
      text: text,
      suggestions: ["Go"],
      scene: 0,
      gist: gist
    )
    next.revise(turn, draft, used: used)
    return next
  }

  func testWhatChanged() {
    XCTAssertEqual(
      revised([.gainGold(2)]).revised,
      .changes
    )
    XCTAssertEqual(
      revised(text: ["Gone."]).revised,
      .text
    )
    XCTAssertEqual(
      revised(
        [.gainGold(2)], text: ["Gone."]
      ).revised,
      .both
    )
    let rest = revised(gist: "Ate.")
    XCTAssertEqual(rest.revised, .rest)
    XCTAssertTrue(rest.fixed)
  }

  /// A correction that changed nothing,
  /// or couldn't be used, revised
  /// nothing.
  func testNothingChanged() {
    let same = revised()
    XCTAssertFalse(same.fixed)
    XCTAssertNil(same.revised)
    let unused = revised(
      [.gainGold(2)], used: false
    )
    XCTAssertFalse(unused.fixed)
    XCTAssertNil(unused.revised)
  }

  /// A correction that leaves out a
  /// move the turn keeps is staged anew
  /// (under "correction") with the same
  /// changes: not a revision.
  func testSameChangesStagedAnew()
    throws {
    let place = Effect.move(
      item: "lantern", place: "in hand"
    )
    var old = turn
    let hold = Stage(
      action: "hold", effects: [place]
    )
    old.stages.insert(hold, at: 0)
    var next = old
    next.stages = try XCTUnwrap(
      TurnRunner.stages(
        old.stages, fixed: [.gainGold(1)]
      )
    )
    XCTAssertNotEqual(
      next.stages, old.stages
    )
    XCTAssertEqual(next.effects, old.effects)
    next.revise(old, draft, used: true)
    XCTAssertFalse(next.fixed)
    XCTAssertNil(next.revised)
  }

  /// Rolls shown elsewhere in the same
  /// text are a revision of the rest.
  func testRollsMoved() {
    var old = turn
    old.rolls = [
      Roll(
        action: "eat",
        label: "Eat",
        target: 1,
        result: 2,
        after: 0
      ),
    ]
    var next = old
    next.rolls[0].after = 1
    next.revise(old, draft, used: true)
    XCTAssertEqual(next.revised, .rest)
  }

  func testNotes() {
    XCTAssertEqual(
      Revision.changes.note,
      "Narrator revised the changes"
    )
    XCTAssertEqual(
      Revision.text.note,
      "Narrator revised the story text"
    )
    XCTAssertEqual(
      Revision.both.note,
      "Narrator revised the changes and "
        + "the story text"
    )
    XCTAssertEqual(
      Revision.rest.note,
      "Narrator revised only the summary, "
        + "journal or where rolls show"
    )
  }

  /// The turn's row says it under how
  /// the review came out, and the mark
  /// carries it from the turn.
  func testRow() {
    let mark = revised(text: ["Gone."])
      .mark(.corrected)
    XCTAssertEqual(mark.revised, .text)
    let entry = Entry(
      id: "t",
      message: "Eat",
      rolls: [],
      text: [],
      effects: [],
      mark: mark
    )
    XCTAssertEqual(
      entry.notes,
      [
        "Keeper disagreed; narrator revised "
          + "the turn; Keeper agreed",
        "Narrator revised the story text",
        "Waited 0 seconds",
      ]
    )
  }

  /// A turn saved before 0.7.5 has none,
  /// and a mark from then reads as before.
  func testOlderSave() throws {
    let data = try JSONEncoder().encode(
      revised([.gainGold(2)])
    )
    let read = try JSONSerialization
      .jsonObject(with: data)
    var tree = try XCTUnwrap(
      read as? [String: Any]
    )
    XCTAssertNotNil(
      tree.removeValue(forKey: "revised")
    )
    let old = try JSONDecoder().decode(
      Pending.self,
      from: JSONSerialization.data(
        withJSONObject: tree
      )
    )
    XCTAssertTrue(old.fixed)
    XCTAssertNil(old.revised)
    let mark = try JSONDecoder().decode(
      Mark.self,
      from: Data(
        """
        {"outcome": "corrected", \
        "questions": 0, "refused": 0, \
        "waited": {"telling": 1, \
        "reviewing": 2}}
        """.utf8
      )
    )
    XCTAssertNil(mark.revised)
  }
}
