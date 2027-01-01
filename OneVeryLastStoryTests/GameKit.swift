@testable import OneVeryLastStory
import XCTest

/// What the tests of games share: the
/// character with 5 gold, Bram beside them,
/// and Hobb, an innkeeper with 4 gold.
struct GameKit {
  let place = PlaceKit()

  static let gold = Gear.gold.rawValue

  static var hobb: Companion {
    var made = FightKit.sheet(
      "Hobb", [Layer("Apron", 3)]
    )
    made.items = [Stack(.gold, count: 4)]
    return made
  }

  /// Lots for 2 gold each, agreed to.
  static var lots: Table {
    var made = Table(
      game: "Lots", others: ["hobb"]
    )
    made.stakes = [
      Stake(what: "Gold", count: 2),
      Stake(
        who: "HOBB", what: gold, count: 2
      ),
    ]
    made.isChance = true
    made.isAgreed = true
    return made
  }

  /// Riddles with Hobb, for a favor.
  static var riddle: Table {
    var made = Table(
      game: "Riddles", others: ["Hobb"]
    )
    made.stakes = [
      Stake(who: "Hobb", what: "a hot meal"),
      Stake(what: gold, count: 1),
    ]
    made.answer = "an echo"
    return made
  }

  func save() throws -> Save {
    var save = try place.save()
    save.items = [Stack(.gold, count: 5)]
    save.others.append(Self.hobb)
    return save
  }

  static func set(
    _ table: Table,
    _ action: String = "a"
  ) -> Step {
    .game(
      Bid(action: action, move: .set(table))
    )
  }

  static func settle(
    _ winner: Victor? = nil,
    _ action: String = "a"
  ) -> Step {
    .game(
      Bid(
        action: action,
        move: .settle(winner)
      )
    )
  }

  static let stop = Step.game(
    Bid(action: "off", move: .stop)
  )

  /// `save` after a turn of `steps`, with
  /// `die`'s draws: first of those left, one
  /// for each.
  @MainActor
  func play(
    _ steps: [Step],
    on save: Save,
    _ die: [Int] = [],
    _ table: (any Reviewer)? = nil,
    patience: Int = 0
  ) async throws -> Save {
    let harm = place.fight.harm
    let game = harm.campaign(save)
    let fake = FakeDie(die)
    let end = Step.finish(
      harm.ending("Done.", nil)
    )
    let runner = TurnRunner(
      narrator: ScriptNarrator(
        steps + [end]
      ),
      reviewer: table
        ?? Agreeing(harm.kit.watch),
      store: harm.kit.store,
      patience: patience,
      cast: fake.cast,
      now: TurnKit.still,
      roll: fake.roll
    ) { "turn" }
    harm.kit.watch.campaign = game
    try await runner.play("I play", in: game)
    return try XCTUnwrap(game.save)
  }

  /// Why the app refuses `steps`.
  @MainActor
  func refusal(
    _ steps: [Step],
    on save: Save
  ) async throws -> String {
    let next = try await play(
      steps, on: save, patience: 3
    )
    let refused = next.log.last?.mark?.notes
    return refused?.joined() ?? ""
  }

  static func count(
    _ save: Save,
    of who: String? = nil
  ) -> Int? {
    save.holding(gold, of: who)?.count
  }
}
