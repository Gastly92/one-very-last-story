@testable import OneVeryLastStory
import XCTest

/// What the tests of time share: a character
/// with needs and pools, and a turn of so
/// many minutes.
struct TimeKit {
  let harm = HarmKit()

  /// The character, hungry and tired for so
  /// many minutes, their mana spent.
  func save(
    hungry: Int = 0,
    tired: Int = 0
  ) -> Save {
    var save = harm.save
    save.upkeep.needs = [
      need("Hunger", 480, hungry),
      need("Sleep", 960, tired),
    ]
    save.pools = [
      pool("Mana", Refill(
        how: "with sleep", need: "sleep"
      )),
      pool("Light", Refill(
        how: "at sunrise",
        every: Upkeep.day,
        first: 360
      )),
      pool("Favor", Refill(
        how: "at a shrine"
      )),
      pool("Nerve", nil),
    ]
    return save
  }

  private func need(
    _ name: String,
    _ lasts: Int,
    _ since: Int
  ) -> Need {
    Need(
      name: name,
      lasts: lasts,
      words: ["fine", "low", "critical"],
      weighs: ["Nerve"],
      since: since
    )
  }

  private func pool(
    _ name: String,
    _ refill: Refill?
  ) -> Pool {
    Pool(
      name: name,
      now: 1,
      full: 8,
      refill: refill
    )
  }

  /// Plays a turn of `minutes` on `save`,
  /// with `effects` staged and `read`.
  @MainActor
  func play(
    _ save: Save,
    _ minutes: Int,
    _ effects: [Effect] = [],
    read: [Effect]? = nil,
    table: ScriptTable? = nil,
    dice: [Int] = []
  ) async throws -> Save {
    let game = harm.campaign(save)
    try await harm.runner(
      [
        .stage(
          action: "do", effects: effects
        ),
        .finish(harm.ending()),
      ],
      table ?? ScriptTable(
        [Guarding()],
        read: .changes(
          read ?? effects,
          evidence: "",
          minutes: minutes
        )
      ),
      FakeDie(dice)
    )
    .play("Go on", in: game)
    return try XCTUnwrap(game.save)
  }
}
