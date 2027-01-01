@testable import OneVeryLastStory
import XCTest

final class SaveTests: XCTestCase {
  private let played = SeedData.played()

  func testStart() {
    let save = Save.start()
    XCTAssertEqual(
      save.layers.map(\.label),
      ["10 of 10"]
    )
    XCTAssertEqual(save.gold, 5)
    XCTAssertEqual(
      save.suggestions.first,
      "Pick the chest’s lock"
    )
    XCTAssertEqual(
      save.rollSummary, "No rolls yet."
    )
    XCTAssertNil(save.footer)
    XCTAssertEqual(save.story.count, 1)
  }

  func testStory() {
    let story = played.story
    XCTAssertEqual(
      story.map(\.kind),
      [
        .narration, .player, .detail,
        .narration, .narration,
        .detail, .detail, .detail,
      ]
    )
    XCTAssertEqual(
      story.map(\.id), Array(0..<8)
    )
    XCTAssertEqual(
      story[2].text,
      "Pick the chest’s lock: rolled 14 + "
        + "2 (Lockpicking) = 16, "
        + "needed 10: success"
    )
    XCTAssertEqual(
      story[5...].map(\.text),
      [
        "Gold +5", "Rope +1",
        "Now at: The top room",
      ]
    )
  }

  func testPendingTurnInStoryAndDice() {
    var save = played
    let roll = Roll(
      action: "dagger",
      label: "Draw your dagger",
      target: 12,
      result: 3
    )
    save.pending = Pending(
      id: "p",
      start: 1,
      message: "Draw your dagger",
      rolls: [roll]
    )
    XCTAssertEqual(
      save.story.suffix(2).map(\.text),
      [
        "Draw your dagger",
        "Draw your dagger: rolled 3, "
          + "needed 12: failure",
      ]
    )
    let rows = save.rolls
    XCTAssertEqual(rows.map(\.turn), [2, 1])
    XCTAssertEqual(
      rows[0].id,
      ["2", "dagger", nil]
    )
    XCTAssertEqual(
      rows[0].title,
      "Turn 2: Draw your dagger"
    )
    XCTAssertEqual(
      rows[0].detail,
      "Rolled 3, needed 12: failure"
    )
    XCTAssertEqual(
      rows[1].detail,
      "Rolled 14 + 2 (Lockpicking) = 16, "
        + "needed 10: success"
    )
    XCTAssertEqual(
      save.rollSummary, "2 rolls"
    )
    XCTAssertEqual(
      played.rollSummary, "1 roll"
    )
    XCTAssertFalse(save.canSend("Go"))
  }

  /// The draft shows while it's reviewed.
  func testDraftInStory() {
    var save = played
    save.pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    save.pending?.draft = Ending(
      text: ["Too slow."],
      suggestions: [],
      scene: 2
    )
    XCTAssertEqual(
      save.story.last?.text, "Too slow."
    )
  }

  func testCanSend() {
    XCTAssertTrue(played.canSend(" Go "))
    XCTAssertFalse(played.canSend(" \n"))
    var asked = played
    asked.pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    XCTAssertFalse(asked.canSend("Left"))
    asked.pending?.question = "Which?"
    XCTAssertTrue(asked.canSend("Left"))
    XCTAssertFalse(asked.canSend(" "))
    var over = played
    over.suggestions = []
    XCTAssertTrue(over.isOver)
    XCTAssertFalse(over.canSend("Go"))
    XCTAssertEqual(
      over.footer,
      "This story has ended. Tap + in "
        + "the list to start a new one."
    )
  }

  func testReceipts() {
    let effects: [Effect] = [
      .gainGold(2), .spendGold(1),
      .add(item: "rope", count: 1),
      .use(item: "arrow", count: 3),
      .hurt(2), .heal(1),
    ]
    XCTAssertEqual(
      effects.map(\.receipt),
      [
        "Gold +2", "Gold −1", "Rope +1",
        "arrow −3", "Harm 2", "Mended 1",
      ]
    )
  }

  func testGear() {
    XCTAssertEqual(
      Gear.allCases.map(\.name),
      [
        "Gold", "Lantern", "Lockpicks",
        "Dagger", "Rope", "Lucky charm",
      ]
    )
    XCTAssertEqual(
      Stack(item: "arrow", count: 1).name,
      "arrow"
    )
  }

  func testSuggestionsShown() {
    let all = ["A", "B", "C", "D"]
    XCTAssertEqual(
      Suggestions.shown(all, count: 0), []
    )
    XCTAssertEqual(
      Suggestions.shown(all, count: 2),
      ["A", "B"]
    )
    XCTAssertEqual(
      Suggestions.shown(all, count: 9), all
    )
    XCTAssertEqual(
      Suggestions.shown(all, count: -1), []
    )
  }

  func testRoundTrip() throws {
    var save = played
    var pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    pending.draft = Ending(
      text: ["Done."],
      suggestions: ["Run"],
      scene: 1
    )
    pending.told = ["So far."]
    pending.question = "Which pouch?"
    pending.answers = ["Left"]
    save.pending = pending
    let json = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: json
      ),
      save
    )
  }

  func testD20() {
    for _ in 0..<100 {
      XCTAssertTrue(
        (1...20).contains(Dice.d20())
      )
    }
  }
}
