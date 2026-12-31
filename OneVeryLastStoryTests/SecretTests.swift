@testable import OneVeryLastStory
import XCTest

/// What's hidden on a sheet: how the Keeper
/// gives it, what becomes of it, and
/// how a search is asked for.
@MainActor
final class SecretTests: XCTestCase {
  private let kit = SearchKit()

  /// Found things join what's seen on them:
  /// more of the same, or a thing of its
  /// own. One who's gone keeps theirs.
  func testReveal() throws {
    var save = kit.save
    save.others[1].secrets.append(
      Secret(
        stack: Stack(
          item: "halberd", count: 2
        ),
        target: 5
      )
    )
    let found = Found(
      who: "stair guard",
      items: ["brass key", "halberd"]
    )
    let next = try save.applying(
      [
        .search(found),
        .search(Found(who: "Nobody")),
      ]
    )
    XCTAssertEqual(
      next.others[1].items,
      [
        Stack(item: "halberd", count: 3),
        SearchKit.key.stack,
      ]
    )
    let effect = Effect.search(found)
    XCTAssertEqual(
      try JSONDecoder().decode(
        Effect.self,
        from: try JSONEncoder().encode(
          effect
        )
      ),
      effect
    )
    XCTAssertEqual(
      effect.receipt, "stair guard"
    )
    XCTAssertTrue(effect.isNote)
    XCTAssertFalse(effect.counts)
    XCTAssertFalse(effect.wounds)
    XCTAssertEqual(
      ToolEffect(effect).kind, "search"
    )
    XCTAssertEqual(
      try ChatGPT.json([effect]), "[]"
    )
  }

  /// What the story told they have isn't
  /// hidden by a sheet made later.
  func testFill() {
    var told = Companion(
      name: "Stair guard",
      items: [
        Stack(item: "Brass key", count: 1),
      ]
    )
    told.fill(from: kit.save.others[1])
    XCTAssertEqual(told.secrets, [])
    var plain = Companion(
      name: "Stair guard", items: []
    )
    plain.fill(from: kit.save.others[1])
    XCTAssertEqual(
      plain.secrets, [SearchKit.key]
    )
  }

  /// Whoever the player goes on as knows
  /// what they hide.
  func testOpened() {
    let one = kit.save.others[1].opened
    XCTAssertEqual(
      one.items.map(\.item),
      ["halberd", "brass key"]
    )
    XCTAssertEqual(one.secrets, [])
  }

  /// The Keeper marks what's hidden, within
  /// bounds; a 0 it filled in means seen,
  /// and only a crowd has a one.
  func testMakes() throws {
    let sheets = try ChatGPTReviewer.sheets(
      ToolCall(
        name: "make",
        arguments: Data("""
          {"sheets": [{"name": "Guards", \
          "layers": [{"name": "Grit", \
          "size": 4}], "items": [ \
          {"item": "pike", "count": 3, \
          "hidden": 0, "one": false}, \
          {"item": "key", "count": 1, \
          "hidden": 15, "one": true, \
          "place": "in a hem"}, \
          {"item": "coin", "count": 9, \
          "hidden": 90}]}]}
          """.utf8)
      )
    )
    XCTAssertEqual(
      sheets[0].items.map(\.item), ["pike"]
    )
    XCTAssertEqual(
      sheets[0].secrets.map(\.target),
      [15, 25]
    )
    XCTAssertEqual(
      sheets[0].secrets.map(\.holder),
      [0, nil]
    )
    XCTAssertEqual(
      sheets[0].secrets[0].stack.place,
      "in a hem"
    )
  }

  /// Who has the one thing is the app's
  /// draw; alone, it's whoever is there.
  func testDeal() {
    var crowd = SearchKit.guardsman("Guards")
    var one = SearchKit.key
    one.holder = 0
    crowd.secrets = [one, SearchKit.key]
    let runner = kit.fight.runner(
      [], FightTable(), FakeDie([4])
    )
    for (size, holder) in [
      (6, 3), (1, nil),
    ] {
      crowd.count = size
      let dealt = runner.deal(
        [crowd],
        for: Casting(
          save: kit.save, people: [crowd]
        )
      )
      XCTAssertEqual(
        dealt[0].secrets.map(\.holder),
        [holder, nil]
      )
    }
  }

  /// `search` as a model calls it: with
  /// blanks for none, held to bounds, and
  /// refused with no one to search.
  func testTool() throws {
    func step(
      _ json: String
    ) throws -> Step {
      try Tools.step(
        for: ToolCall(
          name: "search",
          arguments: Data(json.utf8)
        ),
        scene: 0
      )
    }
    XCTAssertEqual(
      try step("""
        {"action": "a", "of": " Guard ", \
        "label": "Look", "who": "", \
        "strength": " ", "target": 0, \
        "play": 9}
        """),
      .search(
        Frisk(
          action: "a",
          who: "Guard",
          attempt: Request.Try(
            label: "Look"
          ),
          play: 5
        )
      )
    )
    XCTAssertThrowsError(
      try step("""
        {"action": "a", "of": " ", \
        "label": "Look"}
        """)
    ) {
      XCTAssertEqual(
        $0 as? ToolError, .invalid("search")
      )
    }
    let full = kit.frisk(
      "Guard", target: 9, by: "Bram"
    )
    XCTAssertEqual(
      try Tools.step(
        for: Tools.call(for: full), scene: 0
      ),
      full
    )
  }
}
