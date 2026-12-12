@testable import OneVeryLastStory
import XCTest

/// A store whose saves can fail. Conforms
/// in an extension, so it isn't inferred
/// to be main-actor-only and tests can make
/// one as a property.
final class FakeStore {
  /// Saves (counted from 1) that fail.
  var failing: Set<Int> = []
  var saves = 0

  func save() throws {
    saves += 1
    if failing.contains(saves) {
      throw CocoaError(.fileWriteOutOfSpace)
    }
  }
}

extension FakeStore: Saving {}

/// Dice with set results, counting rolls.
@MainActor
final class FakeDie {
  private var results: [Int]
  private(set) var rolls = 0

  init(_ results: [Int]) {
    self.results = results
  }

  func roll() -> Int {
    rolls += 1
    return results.isEmpty
      ? 1 : results.removeFirst()
  }
}

/// Sneak behind a wall, then shoot: the shot
/// costs an arrow, staged before its roll,
/// and is never tried if sneaking fails.
struct ShootNarrator: Narrator {
  static let arrow = Effect.use(
    item: "arrow", count: 1
  )

  private func ending(
    _ text: String
  ) -> Step {
    .finish(
      Ending(
        text: [text],
        suggestions: ["Run"],
        scene: 0
      )
    )
  }

  func next(_ context: TurnContext) -> Step {
    let turn = context.pending
    guard let sneak = turn.roll(for: "sneak")
    else {
      return .roll(
        Request(
          action: "sneak",
          label: "Sneak behind the wall",
          target: 10
        )
      )
    }
    guard sneak.passed else {
      return ending("The guard stops you.")
    }
    guard let shot = turn.roll(for: "shoot")
    else {
      return .roll(
        Request(
          action: "shoot",
          label: "Shoot the guard",
          target: 12,
          cost: [Self.arrow]
        )
      )
    }
    let hit = shot.passed
    return ending(hit ? "Hit." : "Miss.")
  }
}

/// Steps given in advance.
actor ScriptNarrator: Narrator {
  private var steps: [Step]

  init(_ steps: [Step]) {
    self.steps = steps
  }

  func next(_: TurnContext) -> Step {
    steps.removeFirst()
  }
}

/// Holds its answer until `open()`, so a
/// test can change the save meanwhile.
actor GateNarrator: Narrator {
  private let step: Step
  private var held:
    CheckedContinuation<Void, Never>?
  private var waiter:
    CheckedContinuation<Void, Never>?

  init(_ step: Step) {
    self.step = step
  }

  func next(_: TurnContext) async -> Step {
    await withCheckedContinuation {
      held = $0
      waiter?.resume()
      waiter = nil
    }
    return step
  }

  /// Returns once `next` is held.
  func reached() async {
    guard held == nil else {
      return
    }
    await withCheckedContinuation {
      waiter = $0
    }
  }

  func open() {
    held?.resume()
    held = nil
  }
}

/// Never finishes.
struct LoopNarrator: Narrator {
  func next(_: TurnContext) -> Step {
    .stage(action: "same", effects: [])
  }
}

/// What the turn tests share.
struct TurnKit {
  let store = FakeStore()
  let done = Ending(
    text: ["Done."],
    suggestions: ["Go"],
    scene: 0
  )

  /// A shot at the guard, costing an arrow.
  let shot = Step.roll(
    Request(
      action: "shoot",
      label: "Shoot",
      target: 5,
      cost: [ShootNarrator.arrow]
    )
  )

  /// The sample, with five arrows.
  @MainActor
  func campaign() -> Campaign {
    let campaign = Campaign.sample(
      at: .distantPast
    )
    var save = Save.start()
    save.items.append(
      Stack(item: "arrow", count: 5)
    )
    campaign.keep(save)
    return campaign
  }

  @MainActor
  func runner(
    _ narrator: any Narrator,
    _ die: FakeDie = FakeDie([])
  ) -> TurnRunner {
    TurnRunner(
      narrator: narrator,
      store: store,
      roll: die.roll
    ) { "turn" }
  }

  @MainActor
  func arrows(_ campaign: Campaign) -> Int? {
    campaign.save?.items
      .first { $0.item == "arrow" }?
      .count
  }

  /// Plays `message`, expecting `expected`.
  @MainActor
  func refuse<Expected>(
    _ message: String,
    in campaign: Campaign,
    with narrator: any Narrator,
    as expected: Expected,
    die: FakeDie = FakeDie([]),
    file: StaticString = #filePath,
    line: UInt = #line
  ) async where Expected: Error & Equatable {
    do {
      try await runner(narrator, die)
        .play(message, in: campaign)
      XCTFail(
        "Played", file: file, line: line
      )
    } catch {
      XCTAssertEqual(
        error as? Expected,
        expected,
        file: file,
        line: line
      )
    }
  }
}
