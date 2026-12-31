@testable import OneVeryLastStory
import XCTest

/// The Keeper's checks and the judge's
/// rulings from a script; the Guardian
/// never stops anything. With no check left
/// the Keeper reads no change.
actor LivesTable: Reviewer {
  private var reads: [Review]
  private var fates: [Fate]
  private let sheet: Companion?
  private(set) var requests:
    [ReviewRequest] = []
  private(set) var trials: [Trial] = []

  init(
    _ reads: [Review] = [],
    fates: [Fate] = [],
    sheet: Companion? = nil
  ) {
    self.reads = reads
    self.fates = fates
    self.sheet = sheet
  }

  func review(
    _ request: ReviewRequest
  ) -> Review {
    requests.append(request)
    return reads.isEmpty
      ? .changes([], evidence: "")
      : reads.removeFirst()
  }

  func guarding(
    _ peril: Peril
  ) -> Guarding {
    var met = peril.plain
    met.defense = Defense(
      layer: met.defense?.layer ?? "",
      answer: .through
    )
    return met
  }

  func sentence(_ trial: Trial) -> Fate {
    trials.append(trial)
    return fates.removeFirst()
  }

  func making(
    _ casting: Casting
  ) -> [Companion] {
    sheet.map { [$0] } ?? casting.plain
  }
}

/// What the tests of death and after share:
/// a character with a skill, a pool and a
/// need, Bram beside them, and a guard.
struct LivesKit {
  let fight = FightKit()

  let way = Way(
    how: "Pay the ferryman.",
    things: [
      Stack(item: "moonflower", count: 2),
    ],
    minutes: 600,
    mark: "Cold hands",
    weakens: "archery"
  )

  /// The same, walked by the fallen, at no
  /// cost but their innermost layer.
  var path: Way {
    var own = way
    own.things = []
    own.weakens = ""
    own.isWalked = true
    return own
  }

  var save: Save {
    var start = fight.save
    start.party[0].items = [
      Stack(item: "moonflower", count: 3),
    ]
    start.traits = [
      Trait(
        name: "Archery",
        kind: .ability,
        note: "",
        pool: "Focus",
        cost: 1,
        bonus: 3
      ),
    ]
    start.pools = [
      Pool(name: "Focus", now: 1, full: 4),
    ]
    start.limit = 20
    start.upkeep.needs = [
      Need(
        name: "Hunger",
        lasts: 480,
        words: ["Fed", "Peckish", "Starved"],
        weighs: []
      ),
    ]
    start.journal = [
      Figure(
        name: "Bram",
        kind: .person,
        note: "A friend.",
        bond: "friend"
      ),
    ]
    return start
  }

  /// `start` once its character died, with
  /// `way` back.
  func mourning(
    _ way: Way?,
    _ start: Save? = nil
  ) -> Save {
    var next = start ?? save
    for slot in next.layers.indices {
      next.layers[slot].now = 0
    }
    next.suggestions = []
    next.lives.fallen = [
      Fallen(
        name: "Mara", how: "A cut.", way: way
      ),
    ]
    return next
  }

  /// The end of a turn that kills them.
  func death(
    _ name: String? = "Mara"
  ) -> [Step] {
    var end = Ending(
      text: ["They fall."],
      suggestions: ["Rise"],
      scene: 0,
      gist: "They fell to the guard."
    )
    end.fallen = name
    return [
      fight.finish([fight.blow(nil, nil)]),
      .finish(end),
    ]
  }

  func tell(_ text: String) -> Step {
    .finish(
      Ending(
        text: [text],
        suggestions: ["Rest"],
        scene: 0
      )
    )
  }

  func revive() -> Step {
    .stage(
      action: "rite",
      effects: [.soul(.back("mara"))]
    )
  }

  /// The Keeper's reading of a turn that
  /// brings Mara back.
  func risen(_ minutes: Int = 5) -> Review {
    .changes(
      [.soul(.back("Mara"))],
      evidence: "They breathe.",
      minutes: minutes
    )
  }

  /// `game` after a turn of `steps`.
  @MainActor
  func play(
    _ steps: [Step],
    _ table: LivesTable,
    in game: Campaign
  ) async throws -> Save {
    try await fight
      .runner(steps, table, FakeDie([]))
      .play("On", in: game)
    return try XCTUnwrap(game.save)
  }

  /// `game` once the player chose `path`.
  @MainActor
  func choose(
    _ path: Path,
    _ steps: [Step],
    _ table: LivesTable,
    in game: Campaign
  ) async throws -> Save {
    try await fight
      .runner(steps, table, FakeDie([]))
      .choose(path, in: game)
    return try XCTUnwrap(game.save)
  }
}
