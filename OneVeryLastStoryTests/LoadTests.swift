@testable import OneVeryLastStory
import XCTest

/// Items' details and the load: what's
/// kept, the ledger's rules, the tools'
/// changes, and what the screen and the
/// prompts show.
@MainActor
final class LoadTests: XCTestCase {
  private let rope = Gear.rope.rawValue
  private let coil = Detail(
    note: "Fifty feet.", weight: 4
  )

  /// Bram's rope, noted.
  private var lent: Effect {
    .ally("Bram", .detail(item: rope, coil))
  }

  /// The sample's character with a rope
  /// of 4, a bag of 1 that holds 10, and
  /// a limit of 6.
  private var save: Save {
    get throws {
      try Save.start().applying(
        [
          .add(item: rope, count: 1),
          .add(item: "bag", count: 1),
          .detail(item: rope, coil),
          .detail(
            item: "bag",
            Detail(weight: 1, holds: 10)
          ),
          .limit(6),
        ]
      )
    }
  }

  /// Notes are trimmed and cut; a blank
  /// note and a number out of range are
  /// left out.
  func testKept() {
    let long = String(
      repeating: "n", count: 300
    )
    let kept = Detail(
      note: " " + long, weight: -1, holds: 2
    ).kept
    XCTAssertEqual(
      kept.note?.count, Detail.noteLength
    )
    XCTAssertNil(kept.weight)
    XCTAssertEqual(kept.holds, 2)
    let none = Detail(
      note: " ", weight: Detail.most * 2
    ).kept
    XCTAssertTrue(none.isEmpty)
    XCTAssertFalse(kept.isEmpty)
    XCTAssertEqual(2.5.shown, "2.5")
    XCTAssertEqual(1234.004.plain, "1234")
    XCTAssertEqual(0.01.plain, "0.01")
  }

  /// A detail sets only what it gives;
  /// one for something that isn't there
  /// is dropped. The load counts every
  /// one of a thing, against the limit
  /// and what things hold.
  func testLedger() throws {
    var held = try save
    XCTAssertEqual(held.load, 5)
    XCTAssertEqual(held.room, 16)
    XCTAssertFalse(held.isEncumbered)
    XCTAssertEqual(held.loadLabel, "5 of 16")
    held = try held.applying(
      [
        .add(item: rope, count: 3),
        .detail(
          item: rope, Detail(note: "Wet.")
        ),
        .detail(item: "ghost", coil),
      ]
    )
    let stack = try XCTUnwrap(
      held.items.first { $0.item == rope }
    )
    XCTAssertEqual(
      stack.detail,
      Detail(note: "Wet.", weight: 4)
    )
    XCTAssertEqual(stack.heft, "Weighs 16")
    XCTAssertNil(stack.bonus)
    XCTAssertEqual(
      held.items.last?.bonus,
      "Carries 10 more"
    )
    XCTAssertNil(Save.start().items[0].heft)
    XCTAssertTrue(held.isEncumbered)
    XCTAssertEqual(
      held.loadLabel, "17 of 16: encumbered"
    )
    XCTAssertNil(Save.start().loadLabel)
    XCTAssertFalse(Save.start().isEncumbered)
  }

  /// The ring fills with the load, and is
  /// full at the most and over it.
  func testRing() throws {
    var held = try save
    XCTAssertEqual(held.burden, 5.0 / 16)
    XCTAssertEqual(held.loadTitle, "Load")
    held.limit = 0
    held.items.removeAll {
      $0.item == "bag"
    }
    XCTAssertEqual(held.burden, 1)
    XCTAssertEqual(
      held.loadTitle, "Encumbered"
    )
    held.items = []
    XCTAssertEqual(held.burden, 0)
    held.items = try save.items
    held.limit = -9
    XCTAssertEqual(held.burden, 1)
  }

  /// The small print under an item.
  func testFacts() {
    let bag = Stack(
      item: "bag", count: 1, place: "slung"
    )
    let held = bag.noting(
      Detail(weight: 1, holds: 10)
    )
    XCTAssertEqual(
      held.facts.map(\.text),
      [
        "slung", "Weighs 1",
        "Carries 10 more",
      ]
    )
    XCTAssertEqual(
      Stack(item: "nail", count: 1).facts, []
    )
  }

  /// A limit runs from nothing to
  /// `Detail.most`, whatever is asked; a
  /// companion's things take details too.
  func testLimits() throws {
    let asked = [0, -3, Detail.most * 2, 2.5]
    let kept = [0, 0, Detail.most, 2.5]
    for (limit, most) in zip(asked, kept) {
      let set = try Save.start().applying(
        [.limit(limit)]
      )
      XCTAssertEqual(set.limit, most)
    }
    XCTAssertEqual(
      try Save.start()
        .applying([.limit(0)]).loadLabel,
      "0 of 0"
    )
    let given = try Save.start().applying(
      [
        .join("Bram"),
        .ally(
          "Bram",
          .add(item: rope, count: 1)
        ),
        lent,
      ]
    )
    XCTAssertEqual(
      given.party[0].items[0].weight, 4
    )
    XCTAssertEqual(given.load, 0)
  }

  /// The tools write each change and read
  /// it back; a `describe` that sets
  /// nothing, and a `limit` with no
  /// weight or for a companion, are
  /// refused.
  func testTools() throws {
    let effects: [Effect] = [
      .detail(item: rope, coil),
      .limit(40),
      lent,
    ]
    let step = Step.stage(
      action: "pack", effects: effects
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
    var tool = ToolEffect(
      .detail(item: rope, Detail(note: " "))
    )
    XCTAssertThrowsError(try tool.effect())
    tool = ToolEffect(.limit(40))
    tool.who = "Bram"
    XCTAssertThrowsError(try tool.effect())
    tool.who = nil
    tool.weight = nil
    XCTAssertThrowsError(try tool.effect())
    XCTAssertFalse(effects[0].counts)
    XCTAssertFalse(effects[1].counts)
  }

  /// Weights count in hundredths: 0.1
  /// and 0.2 are exactly 0.3, which a
  /// limit of 0.3 carries; a hundredth
  /// more is too much.
  func testExact() throws {
    var held = Save.start()
    held.items = [
      Stack(item: "a", count: 1)
        .noting(Detail(weight: 0.1)),
      Stack(item: "b", count: 1)
        .noting(Detail(weight: 0.2)),
    ]
    held.limit = 0.3
    XCTAssertEqual(held.load, 0.3)
    XCTAssertFalse(held.isEncumbered)
    XCTAssertEqual(
      held.loadLabel, "0.3 of 0.3"
    )
    held = try held.applying(
      [
        .add(item: "c", count: 1),
        .detail(
          item: "c", Detail(weight: 0.014)
        ),
      ]
    )
    XCTAssertEqual(
      held.items[2].weight, 0.01
    )
    XCTAssertTrue(held.isEncumbered)
    XCTAssertEqual(
      held.loadLabel,
      "0.31 of 0.3: encumbered"
    )
  }

  /// Receipts say what changed; the story
  /// shows none for a note. The changes
  /// and a save with details read back
  /// the same.
  func testReceipts() throws {
    let effects: [Effect] = [
      .detail(item: rope, coil),
      lent,
      .limit(40),
    ]
    XCTAssertEqual(
      effects.map(\.receipt),
      [
        "Rope: noted",
        "Rope: noted (Bram)",
        "Can carry 40",
      ]
    )
    var told = try save
    told.log = [
      Entry(
        id: "t",
        message: "Pack",
        rolls: [],
        text: ["Done."],
        effects: effects
      ),
    ]
    XCTAssertEqual(
      told.story.suffix(2).map(\.text),
      ["Done.", "Can carry 40"]
    )
    let data = try JSONEncoder().encode(told)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Save.self, from: data
      ),
      told
    )
  }
}
