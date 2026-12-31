@testable import OneVeryLastStory
import XCTest

/// Saves from earlier versions still open.
final class SaveVersionTests: XCTestCase {
  private let played = SeedData.played()

  /// A turn 0.3.0 left unfinished opens:
  /// it has no draft, question or answers.
  func testVersion030TurnOpens() throws {
    let json = Data("""
      {"id":"p","start":1,"message":"Shoot",
      "rolls":[{"action":"shoot",
      "label":"Shoot","target":5,
      "result":9}],
      "stages":[{"action":"shoot",
      "effects":[{"use":{"item":"arrow",
      "count":1}}],"isCost":true}]}
      """.utf8)
    let pending = try JSONDecoder().decode(
      Pending.self, from: json
    )
    var expected = Pending(
      id: "p", start: 1, message: "Shoot"
    )
    expected.rolls = [
      Roll(
        action: "shoot",
        label: "Shoot",
        target: 5,
        result: 9
      ),
    ]
    expected.stages = [
      Stage(
        action: "shoot",
        effects: [
          .use(item: "arrow", count: 1),
        ],
        isCost: true
      ),
    ]
    XCTAssertEqual(pending, expected)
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
        // Skills had no numbers then.
        rolls: $0.rolls.map {
          var roll = $0
          roll.strength = nil
          roll.bonus = nil
          return roll
        },
        text: $0.text,
        // Nor were there places.
        effects: $0.effects.filter {
          !$0.isInner
        }
      )
    })
    // Its gold is an item now; its dagger
    // has no place, as before.
    XCTAssertEqual(
      save.items.map(\.item),
      played.items.map(\.item)
    )
    XCTAssertEqual(
      save.items.map(\.count),
      played.items.map(\.count)
    )
    XCTAssertEqual(save.placed, [])
    XCTAssertEqual(
      save.suggestions, Sample.labels(1)
    )
    XCTAssertEqual(save.revision, 2)
    XCTAssertNil(save.pending)
    XCTAssertEqual(save.intro, played.intro)
  }
}
