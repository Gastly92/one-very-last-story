@testable import OneVeryLastStory
import XCTest

/// What the tests of searching share: two
/// guards, and a key that one of them hides.
struct SearchKit {
  let fight = FightKit()

  static let key = Secret(
    stack: Stack(
      item: "brass key",
      count: 1,
      place: "in his boot"
    ),
    target: 10
  )

  /// `name`, hiding `secrets`.
  static func guardsman(
    _ name: String,
    _ secrets: [Secret] = []
  ) -> Companion {
    var made = FightKit.sheet(
      name, [Layer("Orders", 5)]
    )
    made.items = [
      Stack(item: "halberd", count: 1),
    ]
    made.secrets = secrets
    return made
  }

  /// The one by the stairs has the key.
  var save: Save {
    var start = fight.save
    start.others = [
      Self.guardsman("Door guard"),
      Self.guardsman(
        "Stair guard", [Self.key]
      ),
    ]
    return start
  }

  /// The character going through `who`.
  func frisk(
    _ who: String,
    _ action: String = "frisk",
    target: Int? = nil,
    members: Int = 1,
    by searcher: String? = nil
  ) -> Step {
    .search(
      Frisk(
        action: action,
        who: who,
        attempt: Request.Try(
          who: searcher,
          label: "Go through the coat"
        ),
        target: target,
        members: members
      )
    )
  }

  /// Takes the key from the stair guard.
  let taking: [Effect] = [
    .ally(
      "Stair guard",
      .use(item: "brass key", count: 1)
    ),
    .add(item: "brass key", count: 1),
  ]

  /// Plays `steps`, ended plainly, on `game`
  /// and gives what's saved. A refused step
  /// is noted, and the turn goes on.
  @MainActor
  func play(
    _ steps: [Step],
    in game: Campaign,
    _ table: any Reviewer,
    _ die: [Int],
    fixes: [Correction] = []
  ) async throws -> Save {
    let end = fight.finish([])
    let runner = TurnRunner(
      narrator: ScriptNarrator(
        steps + [end], fixes: fixes
      ),
      reviewer: table,
      store: fight.harm.kit.store,
      cast: FakeDie(die).cast,
      now: TurnKit.still,
      roll: FakeDie(die).roll
    ) { "turn" }
    try await runner.play(
      "I search them", in: game
    )
    return try XCTUnwrap(game.save)
  }
}
