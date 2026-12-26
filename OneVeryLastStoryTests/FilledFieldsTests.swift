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
