@testable import OneVeryLastStory
import XCTest

/// What the Keeper puts on people's sheets,
/// how they're saved, and what the story
/// shows of them.
@MainActor
final class PeopleSheetTests: XCTestCase {
  private let fight = FightKit()

  /// What the Keeper makes adds to what the
  /// story told, never over it, and only
  /// once; nobody gets one after they went.
  func testFill() throws {
    var made = fight.guardsman
    made.items = [
      Stack(item: "Key", count: 9),
      Stack(item: "lamp", count: 1),
    ]
    made.traits = [
      Trait(
        name: "Brave", kind: .skill, note: ""
      ),
    ]
    var save = Save.start()
    save.others = [
      Companion(
        name: "Guard",
        items: [Stack(item: "key", count: 1)]
      ),
    ]
    var stray = made
    stray = FightKit.sheet(
      "Nobody", stray.layers
    )
    var again = made
    again.layers = [Layer("Other", 9)]
    let next = try save.applying(
      [
        .sheet(made), .sheet(again),
        .sheet(stray),
      ]
    )
    XCTAssertEqual(next.others.count, 1)
    let sheet = next.others[0]
    XCTAssertEqual(sheet.layers, made.layers)
    XCTAssertEqual(
      sheet.items.map(\.item),
      ["key", "lamp"]
    )
    XCTAssertEqual(sheet.items[0].count, 1)
    XCTAssertEqual(
      sheet.traits.map(\.name), ["Brave"]
    )
  }

  /// Everyone's sheet is saved and read back
  /// the same, and one from before 0.11.0
  /// has no layers yet.
  func testSaves() throws {
    var save = fight.save
    save.others[0].isAway = true
    save.others[0].note = "tired"
    save.others[0].count = 3
    let data = try JSONEncoder().encode(save)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      save
    )
    let old = try JSONDecoder().decode(
      Companion.self,
      from: Data(
        #"{"name":"Bram","items":[]}"#.utf8
      )
    )
    XCTAssertEqual(
      old, Companion(name: "Bram", items: [])
    )
  }

  /// Changes to them are saved the same way,
  /// and have a line each; who came in and a
  /// new sheet are notes.
  func testEffects() throws {
    let effects: [Effect] = [
      .enter(Newcomer(name: "Boy")),
      .sheet(fight.bram),
      .ally("Bram", .heal(1)),
      .ally(
        "Bram",
        .layer(
          .hurt(layer: "Coat", amount: 1)
        )
      ),
    ]
    XCTAssertEqual(
      try JSONDecoder().decode(
        [Effect].self,
        from: try JSONEncoder().encode(
          effects
        )
      ),
      effects
    )
    XCTAssertEqual(
      effects.map(\.receipt),
      [
        "Boy", "Bram", "Mended 1 (Bram)",
        "Coat −1 (Bram)",
      ]
    )
    XCTAssertEqual(
      effects.map(\.isNote),
      [true, true, false, false]
    )
  }

  /// The story lists a companion's leaving,
  /// not a stranger's, and never a sheet.
  func testShown() throws {
    let shown = try fight.save.spelling(
      [
        .sheet(fight.guardsman),
        .leave("Guard"), .leave("Bram"),
      ]
    )
    XCTAssertEqual(shown, [.leave("Bram")])
  }
}
