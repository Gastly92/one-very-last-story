@testable import OneVeryLastStory
import XCTest

/// The Joker asked between turns.
@MainActor
final class TrickTests: XCTestCase {
  private let kit = JokerKit()

  private func game(
    _ save: Save
  ) -> Campaign {
    kit.place.fight.harm.campaign(save)
  }

  /// A hidden roll says when it stirs; what
  /// it does waits for the next turn, which
  /// the narrator tells it in, and the
  /// turn's mark keeps it.
  func testStirs() async throws {
    let game = game(try kit.save())
    let table = JokerTable([
      .prank(kit.bell),
    ])
    let still = await kit.runner(table, 3)
      .trick(game)
    XCTAssertNil(still)
    XCTAssertEqual(
      game.save?.mischief.last, 0
    )
    let runner = kit.runner(table, 2)
    let left = await runner.trick(game)
    XCTAssertNil(left)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(save.mischief.last, 5)
    XCTAssertEqual(
      save.mischief.stir?.what,
      "A bell tolls."
    )
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: Pending(
          id: "t", start: 5, message: "Go"
        ),
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertTrue(
      prompt.contains(
        "notice: A bell tolls."
      )
    )
    try await runner.play("Go", in: game)
    XCTAssertNil(game.save?.mischief.stir)
    XCTAssertEqual(
      game.save?.log.last?.mark?.joker, .stir
    )
    XCTAssertEqual(
      game.save?.turnRows[0].notes.contains(
        "The Joker had a hand in this"
      ),
      true
    )
  }

  /// In trouble, the Guardian asks first,
  /// and the Joker hears it. With no word
  /// from the Guardian, it isn't asked.
  func testBargain() async throws {
    var save = try kit.save()
    save.layers[0].now = 0
    save.layers[1].now = 1
    let table = JokerTable(
      [.prank(kit.light)],
      pleas: ["Some warmth.", nil]
    )
    let runner = kit.runner(table, 5)
    for _ in 0..<2 {
      let game = game(save)
      _ = await runner.trick(game)
      XCTAssertEqual(
        game.save?.mischief.last, 5
      )
    }
    let antics = await table.antics
    XCTAssertEqual(
      antics.map(\.plea), ["Some warmth."]
    )
    let plights = await table.plights
    XCTAssertEqual(
      plights.map(\.trouble),
      [.wasting, .wasting]
    )
  }

  /// One that can't be done is asked again,
  /// once; with no answer it does nothing,
  /// and rests all the same.
  func testAsksAgain() async throws {
    let bad = JokerTable.Answer.prank(
      Prank(act: .event)
    )
    let good = JokerTable.Answer.prank(
      kit.bell
    )
    for (answers, asked) in [
      ([bad, good], 2),
      ([bad, bad, good], 2),
      ([], 2), ([.down, good], 1),
      ([.prank(nil), good], 1),
    ] as [([JokerTable.Answer], Int)] {
      let game = game(try kit.save())
      let table = JokerTable(answers)
      _ = await kit.runner(table).trick(game)
      let count = await table.antics.count
      XCTAssertEqual(count, asked)
      XCTAssertEqual(
        game.save?.mischief.stir?.what,
        answers.count == 2 && asked == 2
          ? kit.bell.notice : nil
      )
      XCTAssertEqual(
        game.save?.mischief.last, 5
      )
    }
  }

  /// What it did while a turn was played
  /// counts from the turn after, if the
  /// character is still there; the turn
  /// didn't wait.
  func testDuringTurn() async throws {
    for place in ["Crypt", "Cave"] {
      let start = try kit.save()
      let game = game(start)
      let gate = Gate()
      let table = JokerTable(
        [.prank(kit.light)], gate: gate
      )
      let stage = Backstage()
      let runner = kit.runner(table)
      _ = await stage.run(
        { game.keep(start) },
        with: runner,
        in: game
      )
      await gate.reached()
      var busy = try XCTUnwrap(game.save)
      busy.pending = Pending(
        id: "t", start: 5, message: "Go"
      )
      game.keep(busy)
      let antic = stage.antic
      // It's asked one thing at a time.
      _ = await stage.run(
        { game.keep(busy) },
        with: runner,
        in: game
      )
      await gate.open()
      await antic?.value
      XCTAssertEqual(game.save, busy)
      busy.pending = nil
      busy.world.lay(PlaceKit.cave)
      try busy.world.arrive(place)
      let after = busy
      _ = await stage.run(
        { game.keep(after) },
        with: kit.runner(table, 20),
        in: game
      )
      XCTAssertEqual(
        game.save?.mischief.stir?.what,
        place == "Crypt"
          ? "A faint light" : nil
      )
      await stage.antic?.value
      await stage.survey?.value
    }
  }

  /// Once it opened a way, the Keeper makes
  /// what's there, while the player reads.
  func testThenMakes() async throws {
    let start = try kit.save()
    let game = game(start)
    let table = JokerTable([
      .prank(kit.light),
    ])
    let stage = Backstage()
    _ = await stage.run(
      { game.keep(start) },
      with: kit.runner(table),
      in: game
    )
    await stage.antic?.value
    await stage.survey?.value
    XCTAssertEqual(
      game.save?.world
        .exit("A faint light")?.goal,
      Sample.top.name
    )
    let sites = await table.sites
    XCTAssertEqual(sites.count, 2)
  }

  /// Nothing stirs in a story that's over or
  /// gone.
  func testOver() async throws {
    var save = try kit.save()
    save.suggestions = []
    let game = game(save)
    let runner = kit.runner(
      JokerTable([.prank(kit.bell)])
    )
    _ = await runner.trick(game)
    runner.land(
      Trick(kit.bell, on: save), in: game
    )
    XCTAssertEqual(game.save, save)
  }

  /// The sample has a Joker too.
  func testSample() throws {
    let sample = Agreeing(
      kit.place.fight.harm.kit.watch
    )
    let save = try kit.save()
    let plea = sample.pleading(
      Plight(save: save, trouble: .stuck)
    )
    XCTAssertEqual(plea, "")
    let prank = sample.stirring(
      Antic(save: save)
    )
    XCTAssertEqual(
      prank?.notice,
      "Somewhere above, a bell rings once."
    )
  }
}
