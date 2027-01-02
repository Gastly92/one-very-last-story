@testable import OneVeryLastStory
import XCTest

/// A thing someone here had on them, once
/// it's the character's, isn't found there
/// again; and names as a model garbles them.
@MainActor
final class PaidTests: XCTestCase {
  private let kit = PlaceKit()

  private func secret(
    _ item: String,
    _ count: Int,
    die: Int? = nil
  ) -> Secret {
    Secret(
      stack: Stack(item: item, count: count),
      target: 2,
      die: die
    )
  }

  /// Thirty promised, on someone, and ten in
  /// the coffin, with a trap of that name.
  private func ready() throws -> Save {
    var save = try kit.save()
    var payer = Companion(
      name: "Payer", items: []
    )
    payer.secrets = [
      secret("gold", 30), secret("key", 1),
    ]
    var gone = Companion(
      name: "Gone", items: []
    )
    gone.secrets = payer.secrets
    gone.isAway = true
    save.others = [gone, payer]
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    save.world.places[slot].spots[0]
      .secrets = [
        secret("gold", 9, die: 4),
        secret("Gold", 10),
      ]
    return save
  }

  private func left(
    _ save: Save
  ) throws -> [[Int]] {
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    let sheets = save.others
      + [save.world.places[slot].spots[0]]
    return sheets.map {
      $0.secrets.map(\.stack.count)
    }
  }

  private func paid(
    _ effects: [Effect]
  ) throws -> [[Int]] {
    var save = try ready()
    save.settle(effects)
    return try left(save)
  }

  func testPaidOnce() throws {
    XCTAssertEqual(
      try paid([
        .add(item: "Gold", count: 30),
      ]),
      [[30, 1], [1], [9, 10]]
    )
    XCTAssertEqual(
      try paid([
        .add(item: "gold", count: 35),
      ]),
      [[30, 1], [1], [9, 5]]
    )
    // Given up by someone, or gained by a
    // stranger: nothing hidden was paid.
    let kept = [[30, 1], [30, 1], [9, 10]]
    XCTAssertEqual(
      try paid([
        .ally(
          "Payer",
          .use(item: "gold", count: 30)
        ),
        .add(item: "gold", count: 30),
      ]),
      kept
    )
    XCTAssertEqual(
      try paid([
        .ally(
          "Payer",
          .add(item: "gold", count: 30)
        ),
      ]),
      kept
    )
  }

  /// With the story nowhere the app knows,
  /// only people are looked at.
  func testNowhere() throws {
    var save = try ready()
    save.world = World()
    save.settle([
      .add(item: "gold", count: 40),
    ])
    XCTAssertEqual(
      save.others.map(\.secrets.count),
      [2, 1]
    )
  }

  /// A name loses what leaked into it, and
  /// is cut after a whole word.
  func testNames() {
    let names = [
      "lamp oil_bad_error: ": "lamp",
      "old tin": "old tin",
      "a_b": "a_b",
      " lamp": " lamp",
    ]
    for (sent, kept) in names {
      XCTAssertEqual(sent.spoken, kept)
      XCTAssertEqual(
        Stack(item: sent, count: 1)
          .tidy
          .item,
        kept
      )
    }
    XCTAssertEqual(
      "two cups of courage".cut(to: 16),
      "two cups of"
    )
    XCTAssertEqual(
      "two cups of".cut(to: 10),
      "two cups"
    )
    XCTAssertEqual(
      "twocups".cut(to: 4), "twoc"
    )
  }

  /// Only what's called a trap is one: a
  /// model gives a loaf of bread a die too.
  func testTraps() throws {
    let sent = """
      [{"item": "loaf", "count": 1, \
      "hidden": 2, "die": 4}, \
      {"item": "loaf", "count": 1, \
      "hidden": 2, "die": 4, \
      "trap": false}, \
      {"item": "wire", "count": 1, \
      "hidden": 2, "die": 4, \
      "trap": true}]
      """
    let things = try JSONDecoder().decode(
      [ToolThing].self, from: Data(sent.utf8)
    )
    XCTAssertEqual(
      things.map(\.secret?.die),
      [nil, nil, 4]
    )
  }
}
