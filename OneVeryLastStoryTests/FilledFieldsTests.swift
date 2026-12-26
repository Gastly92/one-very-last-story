@testable import OneVeryLastStory
import XCTest

/// ChatGPT fills the fields a change
/// doesn't use: blank text, zeroes, an
/// amount of one, an unnamed skill. The
/// change reads as if they were left out.
final class FilledFieldsTests: XCTestCase {
  /// What ChatGPT sent with a change,
  /// from the phone (build 20).
  private let filler = """
    "weight":0,"note":"","who":"",\
    "layer":"","pool":"","holds":0,\
    "skill":{"pool":"","kind":"skill",\
    "name":"","note":"","cost":1}
    """

  private func effect(
    _ fields: String
  ) throws -> Effect {
    try JSONDecoder().decode(
      ToolEffect.self,
      from: Data("{\(fields)}".utf8)
    )
    .effect()
  }

  /// The changes the phone's turn was
  /// refused, and the other kinds.
  func testReadsFilledChanges() throws {
    let roll = "cheese roll"
    let cases: [(String, Effect)] = [
      (
        """
        "amount":1,\(filler),"kind":"use",\
        "place":"","item":"cheese roll"
        """,
        .use(item: roll, count: 1)
      ),
      (
        """
        "amount":1,\(filler),\
        "kind":"move","place":"in hand",\
        "item":"cheese roll"
        """,
        .move(item: roll, place: "in hand")
      ),
      (
        """
        "amount":2,\(filler),"kind":"hurt",\
        "place":"","item":""
        """,
        .hurt(2)
      ),
    ]
    for (fields, expected) in cases {
      XCTAssertEqual(
        try effect(fields), expected
      )
    }
  }

  /// A kind that takes no amount, and a
  /// description's zeroes.
  func testDropsFilledNumbers() throws {
    let roll = "cheese roll"
    let cases: [(String, Effect)] = [
      (
        """
        "amount":1,"kind":"limit",\
        "weight":40,"who":"","item":""
        """,
        .limit(40)
      ),
      (
        """
        "amount":1,"kind":"describe",\
        "note":"Warm.","who":"",\
        "weight":0,"holds":0,\
        "item":"cheese roll"
        """,
        .detail(
          item: roll, Detail(note: "Warm.")
        )
      ),
      (
        """
        "kind":"describe","weight":2,\
        "holds":0,"note":"","who":"",\
        "item":"cheese roll"
        """,
        .detail(
          item: roll, Detail(weight: 2)
        )
      ),
    ]
    for (fields, expected) in cases {
      XCTAssertEqual(
        try effect(fields), expected
      )
    }
  }

  /// A zero that `zero` names is set: the
  /// torn bag holds nothing, so the
  /// character can carry less. One it
  /// doesn't name leaves the old number.
  func testNamedZero() throws {
    let bag = Effect.detail(
      item: "bag",
      Detail(weight: 1, holds: 10)
    )
    let save = try Save.start().applying(
      [.add(item: "bag", count: 1), bag]
    )
    let filled = try effect("""
      "kind":"describe","item":"bag",\
      "note":"Scuffed.","weight":0,\
      "holds":0,"zero":"none"
      """)
    XCTAssertEqual(
      try save.applying([filled])
        .items.last?.holds,
      10
    )
    let torn = try effect("""
      "kind":"describe","item":"bag",\
      "note":"Torn open.","weight":0,\
      "holds":0,"zero":"holds"
      """)
    XCTAssertEqual(
      torn,
      .detail(
        item: "bag",
        Detail(note: "Torn open.", holds: 0)
      )
    )
    let after = try save.applying([torn])
    XCTAssertEqual(
      after.items.last?.holds, 0
    )
    XCTAssertEqual(
      after.items.last?.weight, 1
    )
    XCTAssertEqual(
      try effect("""
        "kind":"describe","item":"bag",\
        "zero":"both"
        """),
      .detail(
        item: "bag",
        Detail(weight: 0, holds: 0)
      )
    )
  }

  /// The tools write a zero and read it
  /// back.
  func testWritesZero() throws {
    let details = [
      Detail(weight: 0),
      Detail(note: "Torn.", holds: 0),
      Detail(weight: 0, holds: 0),
      Detail(weight: 2, holds: 3),
    ]
    let step = Step.stage(
      action: "tear",
      effects: details.map {
        .detail(item: "bag", $0)
      }
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: step), scene: 0
      ),
      step
    )
  }

  /// A named companion's thing stays
  /// theirs, and a field a kind doesn't
  /// take is refused when it says
  /// something.
  func testKeepsWhatIsSaid() throws {
    XCTAssertEqual(
      try effect("""
        "kind":"use","who":"Bram",\
        "item":"rope","amount":1
        """),
      .ally(
        "Bram", .use(item: "rope", count: 1)
      )
    )
    let refused = [
      """
      "kind":"hurt","amount":1,"item":"x"
      """,
      """
      "kind":"join","who":" "
      """,
      """
      "kind":"use","item":" ","amount":1
      """,
    ]
    for fields in refused {
      XCTAssertThrowsError(
        try effect(fields)
      )
    }
  }
}
