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

  /// Two here hide thirty gold each, the
  /// second with a trap of that name, and
  /// so does a spot.
  private func ready() throws -> Save {
    var save = try kit.save()
    var first = Companion(
      name: "First", items: []
    )
    first.secrets = [secret("gold", 30)]
    var payer = Companion(
      name: "Payer", items: []
    )
    payer.secrets = [
      secret("gold", 9, die: 4),
      secret("gold", 30), secret("key", 1),
    ]
    save.others = [first, payer]
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    save.world.places[slot].spots[0]
      .secrets = [secret("gold", 30)]
    return save
  }

  /// How many of each are still hidden once
  /// `effects` are settled, with `count`
  /// gold given by `giver`.
  private func left(
    _ effects: [Effect],
    from giver: String,
    _ count: Int
  ) throws -> [[Int]] {
    var save = try ready()
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(action: "pay", effects: effects),
    ]
    pending.paid = [
      Payment(
        giver: giver,
        getter: "",
        item: "Gold",
        count: count
      ),
    ]
    save.settle(pending)
    let slot = try XCTUnwrap(
      save.world.slot(of: "Crypt")
    )
    let sheets = save.others
      + [save.world.places[slot].spots[0]]
    return sheets.map {
      $0.secrets.map(\.stack.count)
    }
  }

  /// It comes off whoever paid, as much as
  /// was gained, and off no one else.
  func testPaidOnce() throws {
    let gain = Effect.add(
      item: "gold", count: 30
    )
    XCTAssertEqual(
      try left([gain], from: "payer", 30),
      [[30], [9, 1], [30]]
    )
    XCTAssertEqual(
      try left([gain], from: "Payer", 12),
      [[30], [9, 18, 1], [30]]
    )
    let all = [[30], [9, 30, 1], [30]]
    // Someone the app doesn't know, a gain
    // the review left out, or of something
    // else: nothing is taken.
    XCTAssertEqual(
      try left([gain], from: "Nobody", 30),
      all
    )
    XCTAssertEqual(
      try left([], from: "Payer", 30), all
    )
    XCTAssertEqual(
      try left(
        [.add(item: "rope", count: 30)],
        from: "Payer",
        30
      ),
      all
    )
    // Twenty were on their sheet, and the
    // turn took those.
    XCTAssertEqual(
      try left(
        [
          .ally(
            "Payer",
            .use(item: "gold", count: 20)
          ),
          gain,
        ],
        from: "Payer",
        30
      ),
      [[30], [9, 20, 1], [30]]
    )
  }

  /// The narrator says who gave it on the
  /// `add`, and the turn keeps that until
  /// it's told.
  func testNamesGiver() async throws {
    let sent = """
      {"action": "pay", "effects": [ \
      {"kind": "add", "item": "gold", \
      "amount": 30, "from": " Payer "}, \
      {"kind": "add", "item": "rope", \
      "amount": 1}, \
      {"kind": "use", "item": "gold", \
      "amount": 1, "from": "Payer"}]}
      """
    let step = try Tools.step(
      for: ToolCall(
        name: "change",
        arguments: Data(sent.utf8)
      ),
      scene: 0
    )
    guard case let .stage(_, _, paid) = step
    else {
      XCTFail("\(step)")
      return
    }
    XCTAssertEqual(
      paid,
      [
        Payment(
          giver: "Payer",
          getter: "",
          item: "gold",
          count: 30
        ),
      ]
    )
    let turn = TurnKit()
    let game = turn.campaign()
    game.keep(try ready())
    try await turn.runner(
      ScriptNarrator([
        step, .finish(turn.done),
      ])
    )
    .play("Go", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.others.map {
        $0.secrets.map(\.stack.count)
      },
      [[30], [9, 1]]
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
