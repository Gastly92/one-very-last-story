@testable import OneVeryLastStory
import XCTest

/// The Keeper making quests between turns.
@MainActor
final class WeaveTests: XCTestCase {
  private let kit = QuestKit()

  private func game(
    _ save: Save
  ) -> Campaign {
    kit.place.fight.harm.campaign(save)
  }

  /// Made when it's time, not again until it
  /// is; asked once more if none fits; and
  /// with no answer, after the next turn.
  func testWeaves() async throws {
    let good = QuestKit.rumor("a")
    let bad = Quest(name: "b", truth: "T")
    // Each with how often it's asked.
    for (plots, asked) in [
      ([[good]], 1),
      ([[bad], [good]], 2),
      ([[bad], [bad], [good]], 2),
      ([], 2),
      ([nil, [good]], 2),
    ] as [([[Quest]?], Int)] {
      let game = game(try kit.place.save())
      let table = QuestTable(plots)
      let runner = kit.place.runner(
        [], table
      )
      for _ in 0..<2 {
        let left = await runner.weave(game)
        XCTAssertNil(left)
      }
      let times = await table.asked
      XCTAssertEqual(times, asked)
      XCTAssertEqual(
        game.save?.plot.quests,
        plots.count == asked ? [good] : []
      )
      XCTAssertEqual(game.save?.plot.last, 0)
    }
  }

  /// Made while a turn is played, they wait
  /// for its end.
  func testDuringTurn() async throws {
    let start = try kit.place.save()
    let game = game(start)
    let gate = Gate()
    let stage = Backstage()
    let runner = kit.place.runner(
      [],
      QuestTable(
        [[QuestKit.rumor("a")]], gate: gate
      )
    )
    _ = await stage.run(
      { game.keep(start) },
      with: runner,
      in: game
    )
    await gate.reached()
    var busy = try XCTUnwrap(game.save)
    busy.pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    game.keep(busy)
    let antic = stage.antic
    await gate.open()
    await antic?.value
    XCTAssertEqual(game.save, busy)
    busy.pending = nil
    let after = busy
    _ = await stage.run(
      { game.keep(after) },
      with: runner,
      in: game
    )
    XCTAssertEqual(
      game.save?.plot.quests.map(\.name),
      ["a"]
    )
    await stage.antic?.value
    await stage.survey?.value
  }

  /// Nothing for a story that's over, or for
  /// someone else.
  func testOther() async throws {
    var save = try kit.place.save()
    save.suggestions = []
    let game = game(save)
    let runner = kit.place.runner(
      [], QuestTable([[QuestKit.raid]])
    )
    _ = await runner.weave(game)
    let yarn = Yarn(
      hero: "Else",
      revision: 0,
      quests: [QuestKit.raid]
    )
    runner.land(yarn, in: game)
    XCTAssertEqual(game.save, save)
    let other = self.game(
      try kit.place.save()
    )
    runner.land(yarn, in: other)
    XCTAssertEqual(
      other.save?.plot, Plot()
    )
  }

  /// Only what can come up, still can, and
  /// gives nothing hidden away. What its
  /// hook names isn't kept from them.
  func testFits() throws {
    let save = try kit.place.save()
    let raid = QuestKit.raid(save)
    var silent = raid
    silent.hook = ""
    XCTAssertNotNil(save.fitted(silent))
    var endless = raid
    endless.ending = ""
    var nowhere = silent
    nowhere.site = nil
    for bad in [
      endless, nowhere,
      QuestKit.raid(save, -20, 0),
    ] {
      XCTAssertNil(save.fitted(bad))
    }
    var full = save
    full.plot.quests = [raid]
    XCTAssertNil(full.fitted(raid))
    let paths: [
      WritableKeyPath<Quest, String>
    ] = [
      \.hook, \.sign, \.scene, \.ending,
    ]
    for path in paths {
      var loose = raid
      loose[keyPath: path] = "A Needle."
      XCTAssertNil(save.fitted(loose))
    }
    var giver = raid
    giver.giver = "Ring"
    XCTAssertNil(save.fitted(giver))
    var hinted = raid
    hinted.site?.isKnown = false
    hinted.hook = "Meet me in the cave."
    XCTAssertEqual(
      save.fitted(hinted)?.site?.isKnown,
      true
    )
  }

  /// The sample has one too.
  func testSample() {
    let save = kit.place.fight.save
    let made = Sample.quest(save)
    XCTAssertNotNil(save.fitted(made))
  }
}
