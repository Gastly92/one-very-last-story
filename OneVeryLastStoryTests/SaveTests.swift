@testable import OneVeryLastStory
import XCTest

final class SaveTests: XCTestCase {
  private let played = SeedData.played()

  func testStart() {
    let save = Save.start()
    XCTAssertEqual(
      save.healthLabel, "10 of 10"
    )
    XCTAssertEqual(save.gold, 5)
    XCTAssertEqual(
      save.suggestions.first,
      "Pick the chest’s lock"
    )
    XCTAssertEqual(
      save.rollSummary, "No rolls yet."
    )
    XCTAssertEqual(
      save.footer,
      "A scripted sample: it needs no AI "
        + "and no internet."
    )
    XCTAssertEqual(save.story.count, 1)
  }

  func testStory() {
    let story = played.story
    XCTAssertEqual(
      story.map(\.kind),
      [
        .narration, .player, .detail,
        .narration, .narration,
        .detail, .detail,
      ]
    )
    XCTAssertEqual(
      story.map(\.id), Array(0..<7)
    )
    XCTAssertEqual(
      story[2].text,
      "Pick the chest’s lock: rolled 14, "
        + "needed 10: success"
    )
    XCTAssertEqual(
      story[5...].map(\.text),
      ["Gold +5", "Rope +1"]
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
    XCTAssertEqual(rows[0].id, "2-dagger")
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
      "Rolled 14, needed 10: success"
    )
    XCTAssertEqual(
      save.rollSummary, "2 rolls"
    )
    XCTAssertEqual(
      played.rollSummary, "1 roll"
    )
    XCTAssertFalse(save.canSend("Go"))
  }

  func testCanSend() {
    XCTAssertTrue(played.canSend(" Go "))
    XCTAssertFalse(played.canSend(" \n"))
    var over = played
    over.suggestions = []
    XCTAssertTrue(over.isOver)
    XCTAssertFalse(over.canSend("Go"))
    XCTAssertEqual(
      over.footer,
      "The sample ends here. Tap + in the "
        + "list to play it again."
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
        "arrow −3", "Health −2", "Health +1",
      ]
    )
  }

  func testGear() {
    XCTAssertEqual(
      Gear.allCases.map(\.name),
      [
        "Lantern", "Lockpicks", "Dagger",
        "Rope", "Lucky charm",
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
    save.pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    let json = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: json
      ),
      save
    )
  }

  /// A 0.2.0 save opens, its story rebuilt
  /// from the sample.
  func testVersion020SaveOpens() throws {
    let json = Data("""
      {"health":10,"maxHealth":10,"gold":10,
      "items":[{"gear":"lantern","count":1},
      {"gear":"lockpicks","count":2},
      {"gear":"dagger","count":1},
      {"gear":"rope","count":1}],
      "turns":[
      {"scene":0,"choice":0,"roll":14},
      {"scene":1,"choice":7}],
      "scene":1}
      """.utf8)
    let save = try JSONDecoder().decode(
      Save.self, from: json
    )
    XCTAssertEqual(save.log, played.log.map {
      Entry(
        id: "v1-0",
        message: $0.message,
        rolls: $0.rolls,
        text: $0.text,
        effects: $0.effects
      )
    })
    XCTAssertEqual(save.items, played.items)
    XCTAssertEqual(
      save.suggestions, Sample.labels(1)
    )
    XCTAssertEqual(save.revision, 2)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.intro, played.intro)
  }

  func testD20() {
    for _ in 0..<100 {
      XCTAssertTrue(
        (1...20).contains(Dice.d20())
      )
    }
  }
}
