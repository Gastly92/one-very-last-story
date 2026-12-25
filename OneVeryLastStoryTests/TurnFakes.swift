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

/// Steps given in advance, and corrections
/// for a turn the review read differently
/// (none: it keeps the turn as written).
actor ScriptNarrator: Narrator {
  private var steps: [Step]
  private var fixes: [Correction]
  /// What each reconcile was told: the
  /// reviewer's changes and evidence.
  private(set) var reviewed: [[Effect]] = []
  private(set) var evidence: [String] = []

  init(
    _ steps: [Step],
    fixes: [Correction] = []
  ) {
    self.steps = steps
    self.fixes = fixes
  }

  func next(_: TurnContext) -> Step {
    steps.removeFirst()
  }

  func reconcile(
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String
  ) -> Correction {
    self.reviewed.append(reviewed)
    self.evidence.append(evidence)
    return fixes.isEmpty
      ? .keeping(context)
      : fixes.removeFirst()
  }
}

/// Holds whoever passes until `open()`, so a
/// test can change the save meanwhile.
actor Gate {
  private var held:
    CheckedContinuation<Void, Never>?
  private var waiter:
    CheckedContinuation<Void, Never>?

  /// Returns once the test opens the gate.
  func pass() async {
    await withCheckedContinuation {
      held = $0
      waiter?.resume()
      waiter = nil
    }
  }

  /// Returns once someone is held.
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

/// Answers `step`, once let through.
struct GateNarrator: Narrator {
  let step: Step
  let gate: Gate

  func next(_: TurnContext) async -> Step {
    await gate.pass()
    return step
  }
}

/// Finishes at once, then holds its
/// correction at the gate.
struct SlowFixNarrator: Narrator {
  let ending: Ending
  let gate: Gate

  func next(_: TurnContext) -> Step {
    .finish(ending)
  }

  func reconcile(
    _ context: TurnContext,
    reviewed _: [Effect],
    evidence _: String
  ) async -> Correction {
    await gate.pass()
    return .keeping(context)
  }
}

/// Reviews `review`, once let through.
struct GateReviewer: Reviewer {
  let answer: Review
  let gate: Gate

  func review(
    _: ReviewRequest
  ) async -> Review {
    await gate.pass()
    return answer
  }
}

/// Reads gold the narrator never staged,
/// and holds its ruling at the gate.
struct SlowJudge: Reviewer {
  let gate: Gate

  func review(_: ReviewRequest) -> Review {
    .changes([.gainGold(1)], evidence: "")
  }

  func judge(_: Dispute) async -> Ruling {
    await gate.pass()
    return .review
  }
}

/// A reviewer that can't be reached.
struct ReviewDown: Error, Equatable {}

/// Reviews and rulings from a script,
/// keeping what it was asked. `nil` fails
/// (`ReviewDown`); with no ruling left, it
/// keeps the narrator's changes.
actor ScriptReviewer: Reviewer {
  private var reviews: [Review?]
  private var rulings: [Ruling?]
  private(set) var requests:
    [ReviewRequest] = []
  private(set) var disputes: [Dispute] = []

  init(
    _ reviews: [Review?],
    rulings: [Ruling?] = []
  ) {
    self.reviews = reviews
    self.rulings = rulings
  }

  func judge(
    _ dispute: Dispute
  ) throws -> Ruling {
    disputes.append(dispute)
    guard !rulings.isEmpty else {
      return .narrator
    }
    guard let ruling = rulings.removeFirst()
    else { throw ReviewDown() }
    return ruling
  }

  func review(
    _ request: ReviewRequest
  ) throws -> Review {
    requests.append(request)
    guard let review = reviews.removeFirst()
    else { throw ReviewDown() }
    return review
  }
}

/// The campaign `TurnKit.campaign()` made
/// last. Not main-actor-only, so the kit
/// can make one as a property.
final class Watch {
  var campaign: Campaign?
}

/// Agrees with whatever the watched turn
/// staged: for tests about the narrator and
/// the ledger, not review. It peeks at the
/// proposals, which a real reviewer never
/// sees.
@MainActor
final class Agreeing {
  private let watch: Watch

  init(_ watch: Watch) {
    self.watch = watch
  }

  func review(_: ReviewRequest) -> Review {
    .changes(
      watch.campaign?.save?.pending?.effects
        ?? [],
      evidence: ""
    )
  }
}

extension Agreeing: Reviewer {}

/// Never finishes.
struct LoopNarrator: Narrator {
  func next(_: TurnContext) -> Step {
    .stage(action: "same", effects: [])
  }
}

/// What the turn tests share.
struct TurnKit {
  let store = FakeStore()
  let watch = Watch()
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
    watch.campaign = campaign
    return campaign
  }

  /// A clock that stands still: no wait.
  static let start = Moment.now

  static func still() -> Moment { start }

  /// A runner whose reviewer agrees, unless
  /// a test gives one. A refused step
  /// stops the turn at once unless a test
  /// gives `patience`: most scripts end
  /// where their turn stops.
  @MainActor
  func runner(
    _ narrator: any Narrator,
    _ die: FakeDie = FakeDie([]),
    reviewer: (any Reviewer)? = nil,
    patience: Int = 0
  ) -> TurnRunner {
    TurnRunner(
      narrator: narrator,
      reviewer: reviewer ?? Agreeing(watch),
      store: store,
      patience: patience,
      now: Self.still,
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
    reviewer: (any Reviewer)? = nil,
    file: StaticString = #filePath,
    line: UInt = #line
  ) async where Expected: Error & Equatable {
    do {
      try await runner(
        narrator, die, reviewer: reviewer
      )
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
