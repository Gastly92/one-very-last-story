@testable import OneVeryLastStory
import XCTest

/// A turn that ends on a blow: what the
/// Guardian is asked, the dice, and what
/// the layers lose.
@MainActor
final class HarmTests: XCTestCase {
  private let harm = HarmKit()

  /// Plays a turn that ends on `blow`, met
  /// as `guarding` says, with `dice`.
  private func play(
    _ blow: Blow,
    _ guarding: Guarding,
    _ dice: [Int]
  ) async throws -> Save {
    let game = harm.campaign()
    try await harm.runner(
      [.finish(harm.ending("Go", blow))],
      ScriptTable([guarding]),
      FakeDie(dice)
    )
    .play("Look", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertNil(save.pending)
    return save
  }

  private func lines(
    _ save: Save
  ) -> [String] {
    save.story.map(\.text).suffix(
      (save.log[0].hits?.count ?? 0)
        + save.log[0].effects.count
    )
  }

  /// What's past the defense comes off the
  /// layer that met it, then the ones
  /// under it.
  func testLandsAndCarriesOn()
    async throws {
    let save = try await play(
      harm.arrow,
      harm.met(by: " mail", .die(4)),
      [8, 2]
    )
    XCTAssertEqual(
      save.layers.map(\.now), [0, 4]
    )
    XCTAssertEqual(
      lines(save),
      [
        "An arrow: harm 8 − 2 (Mail) = 6",
        "Mail −4", "Grit −2",
      ]
    )
    XCTAssertTrue(
      ChatGPT.story(save)
        .hasSuffix("Grit −2")
    )
  }

  /// A clever play adds to the defense, and
  /// a careless one takes from it; harm is
  /// never below none.
  func testPlayAndNoHarm() async throws {
    var blow = harm.arrow
    blow.play = 3
    var save = try await play(
      blow,
      harm.met(by: "Mail", .die(6)),
      [4, 2]
    )
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(
      lines(save),
      [
        "An arrow: harm 4 − 2 (Mail) "
          + "− 3 (your play), so none",
      ]
    )
    blow.play = -2
    save = try await play(
      blow,
      harm.met(by: "Mail", .die(6)),
      [4, 3]
    )
    XCTAssertEqual(save.health, 7)
  }

  /// Through one layer it meets the next in
  /// with no defense, and past the last
  /// there's none.
  func testThrough() async throws {
    var save = try await play(
      harm.arrow,
      harm.met(by: "Mail", .through),
      [3]
    )
    XCTAssertEqual(
      save.layers.map(\.now), [4, 3]
    )
    XCTAssertEqual(
      lines(save),
      ["An arrow: harm 3", "Grit −3"]
    )
    save = try await play(
      harm.arrow,
      harm.met(by: "Grit", .through),
      [3]
    )
    XCTAssertEqual(
      save.layers.map(\.now), [4, 3]
    )
  }

  /// An immune layer stops anything, even
  /// what no die fits, and nothing's
  /// rolled.
  func testImmune() async throws {
    let save = try await play(
      Blow(what: "the lava", die: nil),
      harm.met(by: "Mail", .immune),
      []
    )
    XCTAssertEqual(save.health, 10)
    XCTAssertEqual(
      lines(save),
      ["The lava: Mail stops it"]
    )
  }

  /// The Guardian sees what's coming and
  /// the character with the turn's changes,
  /// never the die's size; the review is
  /// told the blow is settled. The blow
  /// takes the view of the play from the
  /// turn's first roll.
  func testWhoSeesWhat() async throws {
    let game = harm.campaign()
    let table = ScriptTable(
      [harm.met(by: "Coat", .die(4))],
      read: .changes(
        [], evidence: "", minutes: 5
      )
    )
    let die = FakeDie([2, 6, 1])
    var leap = Request(
      action: "leap",
      label: "Leap",
      target: 10
    )
    leap.play = 2
    var blow = harm.arrow
    blow.play = -5
    try await harm.runner(
      [
        .roll(leap),
        .stage(
          action: "coat",
          effects: [
            .layer(
              .gain(layer: "Coat", amount: 2)
            ),
          ]
        ),
        .finish(harm.ending("Go", blow)),
      ],
      table,
      die
    )
    .play("Leap", in: game)
    let peril = await table.perils.first
    XCTAssertEqual(peril?.blow, "an arrow")
    XCTAssertEqual(
      peril?.layers.map(\.name),
      ["Coat", "Mail", "Grit"]
    )
    let request = await table.requests.first
    XCTAssertEqual(request?.blow, "an arrow")
    XCTAssertEqual(die.sides, [8, 4])
    // 6 − 1 − 2 = 3: the coat's 2, then 1.
    XCTAssertEqual(
      game.save?.layers.map(\.now), [0, 3, 6]
    )
  }

  /// A quiet turn never asks the Guardian.
  func testQuietTurn() async throws {
    let game = harm.campaign()
    let table = ScriptTable()
    try await harm.runner(
      [.finish(harm.ending())],
      table,
      FakeDie([])
    )
    .play("Look", in: game)
    let perils = await table.perils
    XCTAssertTrue(perils.isEmpty)
    XCTAssertNil(game.save?.log[0].hits)
    XCTAssertNil(
      game.save?.log[0].mark?.waited.guarding
    )
  }

  /// The dice are rolled once, however the
  /// turn was corrected, and the blow stays
  /// as it was.
  func testCorrectedOnce() async throws {
    let game = harm.campaign()
    let table = ScriptTable(
      [
        harm.met(by: "Mail", .die(4)),
        harm.met(by: "Mail", .die(4)),
      ],
      read: .changes(
        [.gainGold(1)], evidence: "A coin."
      )
    )
    let die = FakeDie([5, 2])
    try await harm.runner(
      [
        .finish(
          harm.ending("Go", harm.arrow)
        ),
      ],
      table,
      die,
      fixes: [
        Correction(
          effects: [.gainGold(1)],
          text: ["A coin, and it flies."]
        ),
      ]
    )
    .play("Look", in: game)
    let perils = await table.perils
    XCTAssertEqual(perils.count, 2)
    XCTAssertEqual(die.rolls, 2)
    XCTAssertEqual(game.save?.health, 7)
    XCTAssertEqual(
      game.save?.log[0].mark?.outcome,
      .corrected
    )
  }

  /// Every real die, and odd sizes held to
  /// one.
  func testDice() {
    XCTAssertEqual(
      [nil, 0, -1, 1, 4, 7, 8, 11, 100]
        .map(Dice.size),
      [nil, nil, nil, 4, 4, 6, 8, 10, 20]
    )
    XCTAssertTrue(
      (1...4).contains(Dice.cast(4))
    )
  }

  /// The sample's Guardian: the outermost
  /// layer still holding, and none left.
  func testPlainDefense() {
    var worn = harm.save
    worn.layers[0].now = 0
    func plain(
      _ layers: [Layer]
    ) -> String? {
      Peril(
        message: "",
        text: [],
        layers: layers,
        items: [],
        blow: "a stone",
        conditions: []
      )
      .plain.defense?.layer
    }
    XCTAssertEqual(
      plain(worn.layers), "Grit"
    )
    XCTAssertEqual(plain([]), "")
  }
}
