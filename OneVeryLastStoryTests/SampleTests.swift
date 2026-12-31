@testable import OneVeryLastStory
import XCTest

/// The scripted sample, played through the
/// turn engine.
@MainActor
final class SampleTests: XCTestCase {
  private let store = FakeStore()

  /// Plays `message` on `save` with `die`.
  private func play(
    _ message: String,
    on save: Save = .start(),
    die: [Int] = [],
    harm: [Int] = []
  ) async throws -> Save {
    let game = Campaign.sample(at: .now)
    game.keep(save)
    let runner = TurnRunner(
      narrator: ModelNarrator.sample(
        pace: .zero
      ),
      reviewer: SampleReviewer(),
      store: store,
      cast: FakeDie(harm).cast,
      roll: FakeDie(die).roll
    )
    try await runner.play(message, in: game)
    return try XCTUnwrap(game.save)
  }

  private func atStranger() -> Save {
    var save = Save.start()
    save.scene = 1
    return save
  }

  func testTypedTurnsPickAnOption()
    async throws {
    let save = try await play(
      "I climb up the stairs"
    )
    XCTAssertEqual(save.scene, 1)
    XCTAssertTrue(
      save.log[0].rolls.isEmpty
    )
    XCTAssertEqual(
      save.suggestions,
      Sample.labels(1)
    )
    XCTAssertEqual(save.suggestions.count, 4)
  }

  func testLock() async throws {
    let open = try await play(
      "Pick the chest’s lock", die: [10]
    )
    XCTAssertEqual(open.gold, 10)
    XCTAssertEqual(
      open.items.last, Stack(.rope, count: 1)
    )
    XCTAssertEqual(
      open.log[0].rolls.first?.result, 10
    )
    let shut = try await play(
      "open the chest", die: [9]
    )
    XCTAssertEqual(shut.items[1].count, 1)
    XCTAssertEqual(shut.scene, 1)
  }

  func testTowerOptions() async throws {
    let hearth = try await play(
      "search the hearth", die: [5]
    )
    XCTAssertEqual(hearth.gold, 7)
    XCTAssertEqual(
      hearth.world.here?.name,
      "The top room"
    )
    let ashes = try await play(
      "search the hearth", die: [4]
    )
    XCTAssertEqual(ashes.gold, 5)
    XCTAssertEqual(ashes.scene, 1)
    let rest = try await play("wait")
    XCTAssertEqual(rest.gold, 5)
    XCTAssertEqual(rest.scene, 1)
  }

  func testUnknownTurnNudges() async throws {
    let save = try await play("dance")
    XCTAssertEqual(save.scene, 0)
    XCTAssertEqual(
      save.suggestions, Sample.labels(0)
    )
    XCTAssertTrue(
      save.log[0].text[0].hasPrefix(
        "Nothing comes of that."
      )
    )
  }

  func testStrangerOptions() async throws {
    let listen = try await play(
      "Listen to the story", on: atStranger()
    )
    XCTAssertEqual(listen.gold, 8)
    XCTAssertTrue(listen.isOver)
    let hurt = try await play(
      "draw my dagger",
      on: atStranger(),
      die: [11],
      harm: [4, 1]
    )
    XCTAssertEqual(hurt.health, 7)
    let safe = try await play(
      "attack", on: atStranger(), die: [12]
    )
    XCTAssertEqual(safe.health, 10)
    let left = try await play(
      "leave", on: atStranger()
    )
    XCTAssertEqual(left.scene, 2)
  }

  /// The stranger's pocket isn't suggested,
  /// but it can be picked: caught at it,
  /// with nothing turning up, or the button
  /// found.
  func testPocket() async throws {
    for (die, count) in [
      (9, 0), (13, 0), (14, 1),
    ] {
      let save = try await play(
        "Pick their pocket",
        on: atStranger(),
        die: [die]
      )
      XCTAssertEqual(
        save.count(of: "silver button"),
        count
      )
      XCTAssertEqual(save.scene, 2)
      XCTAssertEqual(
        save.log[0].mark?.outcome, .agreed
      )
    }
  }

  func testOffer() async throws {
    let paid = try await play(
      "give them a coin", on: atStranger()
    )
    XCTAssertEqual(paid.gold, 4)
    XCTAssertEqual(
      paid.items.last?.name, "Lucky charm"
    )
    var broke = atStranger()
    broke.gold = 0
    let refused = try await play(
      "offer a coin", on: broke
    )
    XCTAssertEqual(refused.scene, 1)
    XCTAssertEqual(
      refused.log[0].text,
      ["You don’t have what that takes."]
    )
  }

  /// After the end, every turn gets the
  /// nudge (the app hides the text box).
  func testTheEnd() async throws {
    var save = Save.start()
    save.scene = 2
    save.suggestions = ["Go"]
    let after = try await play(
      "Climb the stairs", on: save
    )
    XCTAssertEqual(after.scene, 2)
    XCTAssertTrue(after.isOver)
    XCTAssertTrue(Sample.labels(2).isEmpty)
    XCTAssertEqual(
      Sample.beat(-1).text,
      Sample.beat(0).text
    )
  }

  func testOldTurnWithNoOption() {
    let turn = Turn(
      scene: 0, choice: 9, roll: nil
    )
    XCTAssertNil(
      Sample.entry(for: turn, id: "x")
    )
  }

  /// The sample leans on the skill its
  /// check names, if the character has it.
  func testLeansOnASkill() async throws {
    var save = Save.start()
    save.traits = [SeedData.picks]
    let after = try await play(
      "Pick the lock", on: save, die: [8]
    )
    XCTAssertEqual(after.gold, 10)
    XCTAssertEqual(
      after.log.last?.rolls.first?.sum,
      "8 + 2 (Lockpicking) = 10"
    )
  }
}
