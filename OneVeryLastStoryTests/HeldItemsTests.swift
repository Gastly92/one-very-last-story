@testable import OneVeryLastStory
import XCTest

/// Gold is an item like any other, older
/// saves' gold opens as one, and the story
/// places things: held, worn, balanced on
/// a head, or back in the pack.
final class HeldItemsTests: XCTestCase {
  private let dagger = Gear.dagger.rawValue
  private let hand = "in your hand"

  /// A 0.5.5 save, `gold` apart from its
  /// `items`, with gold gained and spent in
  /// its log and its unfinished turn.
  private func old(
    gold: Int,
    items: String
  ) -> Data {
    Data("""
      {"health":10,"maxHealth":10,
      "gold":\(gold),"items":\(items),
      "intro":["Rain."],"log":[{"id":"a",
      "message":"Loot","rolls":[],
      "text":["Coins."],"effects":[
      {"gainGold":{"_0":2}},
      {"spendGold":{"_0":1}}]}],
      "scene":0,"suggestions":[],
      "revision":1,"pending":{"id":"b",
      "start":1,"message":"Pay",
      "rolls":[],"stages":[{"action":"pay",
      "isCost":false,"effects":[
      {"spendGold":{"_0":3}}]}]}}
      """.utf8)
  }

  /// Older gold opens as the gold item,
  /// first, and older gold changes as its
  /// `add` and `use`; saved again, it's
  /// kept only that way.
  func testOldGoldOpens() throws {
    let save = try JSONDecoder().decode(
      Save.self,
      from: old(
        gold: 7,
        items: #"[{"item":"lantern","#
          + #""count":1}]"#
      )
    )
    XCTAssertEqual(
      save.items,
      [
        Stack(.gold, count: 7),
        Stack(.lantern, count: 1),
      ]
    )
    XCTAssertEqual(
      save.log.first?.effects,
      [.gainGold(2), .spendGold(1)]
    )
    XCTAssertEqual(
      save.pending?.effects,
      [.spendGold(3)]
    )
    let json = try XCTUnwrap(
      String(
        bytes: JSONEncoder().encode(save),
        encoding: .utf8
      )
    )
    XCTAssertFalse(json.contains("Gold"))
    XCTAssertFalse(
      json.contains(#""gold":"#)
    )
    let again = try JSONDecoder().decode(
      Save.self, from: Data(json.utf8)
    )
    XCTAssertEqual(again, save)
  }

  /// Older gold joins a gold item the
  /// narrator already made; none adds no
  /// gold item.
  func testOldGoldMerges() throws {
    let both = try JSONDecoder().decode(
      Save.self,
      from: old(
        gold: 3,
        items: #"[{"item":"gold","#
          + #""count":2}]"#
      )
    )
    XCTAssertEqual(
      both.items, [Stack(.gold, count: 5)]
    )
    let none = try JSONDecoder().decode(
      Save.self,
      from: old(gold: 0, items: "[]")
    )
    XCTAssertEqual(none.items, [])
  }

  /// Older gold that can't join the gold
  /// item without overflowing leaves the
  /// save unreadable (never written over),
  /// rather than crashing; the largest
  /// count that fits still opens.
  func testTooMuchOldGold() throws {
    let coin = #"[{"item":"gold","#
      + #""count":1}]"#
    XCTAssertThrowsError(
      try JSONDecoder().decode(
        Save.self,
        from: old(gold: .max, items: coin)
      )
    )
    let most = try JSONDecoder().decode(
      Save.self,
      from: old(
        gold: .max - 1, items: coin
      )
    )
    XCTAssertEqual(
      most.items,
      [Stack(.gold, count: .max)]
    )
  }

  /// The story moves what the character
  /// has; more of it stays where it is,
  /// and something they don't have can't
  /// be placed.
  func testPlacing() throws {
    let start = Save.start()
    XCTAssertEqual(
      start.placed.map(\.item), [dagger]
    )
    XCTAssertEqual(
      start.packed.map(\.item),
      ["gold", "lantern", "lockpicks"]
    )
    let drawn = try start.applying([
      .move(item: dagger, place: hand),
      .add(item: dagger, count: 1),
    ])
    XCTAssertEqual(
      drawn.placed,
      [
        Stack(
          .dagger, count: 2, place: hand
        ),
      ]
    )
    let away = try drawn.applying([
      .move(item: dagger, place: nil),
    ])
    XCTAssertEqual(away.placed, [])
    XCTAssertThrowsError(
      try start.applying([
        .move(item: "bell", place: hand),
      ])
    ) {
      XCTAssertEqual(
        $0 as? LedgerError,
        .missing("bell")
      )
    }
  }

  func testReceipts() {
    XCTAssertEqual(
      [
        Effect.move(
          item: dagger, place: hand
        ),
        .move(item: "bell", place: nil),
      ]
      .map(\.receipt),
      [
        "Dagger: in your hand",
        "bell put away",
      ]
    )
  }

  /// Where things are doesn't count: a
  /// reading that places something else,
  /// even something the character lacks,
  /// still agrees.
  func testPlacesDontCount() {
    let bell = Effect.add(
      item: "bell", count: 1
    )
    let save = Save.start()
    let ghost = Effect.move(
      item: "ghost", place: hand
    )
    let held = Effect.move(
      item: "bell", place: hand
    )
    XCTAssertTrue(
      save.agrees(
        [bell, ghost], with: [bell, held]
      )
    )
    XCTAssertFalse(
      save.agrees(
        [held], with: [bell]
      )
    )
  }

  /// `move` through the tools, with and
  /// without `at`; `add` needs an amount.
  func testPlaceTool() throws {
    let effects: [Effect] = [
      .move(item: dagger, place: hand),
      .move(item: dagger, place: nil),
    ]
    let step = Step.stage(
      action: "draw", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step),
        scene: 0
      ),
      step
    )
    let bare = ToolEffect(
      .add(item: "bell", count: 1)
    )
    var missing = bare
    missing.amount = nil
    XCTAssertThrowsError(
      try missing.effect()
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("add")
      )
    }
  }

  /// ChatGPT sees where each thing is.
  func testListing() {
    XCTAssertEqual(
      ChatGPT.items(Save.start().items),
      "gold ×5, lantern ×1, lockpicks ×2, "
        + "dagger ×1 (sheathed at your hip)"
    )
  }

  /// Every kind of change saves and opens
  /// again as itself.
  func testEffectsRoundTrip() throws {
    let all: [Effect] = [
      .add(item: dagger, count: 2),
      .use(item: dagger, count: 1),
      .hurt(3),
      .heal(2),
      .move(item: dagger, place: hand),
      .move(item: dagger, place: nil),
    ]
    let data = try JSONEncoder().encode(all)
    XCTAssertEqual(
      try JSONDecoder().decode(
        [Effect].self, from: data
      ),
      all
    )
  }
}
