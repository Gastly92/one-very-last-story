@testable import OneVeryLastStory
import XCTest

/// Everyone who has a say in a fight, from
/// a script, keeping what each was asked:
/// the Keeper's checks and sheets, the
/// Guardian's answers and the judge's word
/// on a plan (the narrator's: it ends them).
/// `nil` can't be reached
/// (`ReviewDown`); with none left, an
/// answer can't be used.
actor FightTable: Reviewer {
  private var wards: [[Ward]]
  private var guards: [Guarding?]
  private var sheets: [[Companion]?]
  private var ends: [Ruling?]
  private(set) var requests:
    [ReviewRequest] = []
  private(set) var perils: [Peril] = []
  private(set) var castings: [Casting] = []
  private(set) var claims: [Claim] = []

  init(
    wards: [[Ward]] = [],
    guards: [Guarding?] = [],
    sheets: [[Companion]?] = [],
    ends: [Ruling?] = []
  ) {
    self.wards = wards
    self.guards = guards
    self.sheets = sheets
    self.ends = ends
  }

  private static func next<Answer>(
    _ answers: inout [Answer?]
  ) throws -> Answer {
    guard !answers.isEmpty else {
      throw Refused.silent("the script")
    }
    guard let answer = answers.removeFirst()
    else { throw ReviewDown() }
    return answer
  }

  func review(
    _ request: ReviewRequest
  ) -> Review {
    requests.append(request)
    let met = wards.isEmpty
      ? [] : wards.removeFirst()
    return .changes(
      [],
      evidence: "",
      asides: Asides(wards: met)
    )
  }

  func guarding(
    _ peril: Peril
  ) throws -> Guarding {
    perils.append(peril)
    return try Self.next(&guards)
  }

  func making(
    _ casting: Casting
  ) throws -> [Companion] {
    castings.append(casting)
    return try Self.next(&sheets)
  }

  func finishing(
    _ claim: Claim
  ) throws -> Bool {
    claims.append(claim)
    return try Self.next(&ends) == .narrator
  }
}

/// What the tests of fights share: Bram
/// beside the character, and a guard.
struct FightKit {
  let harm = HarmKit()

  let bram = Self.sheet(
    "Bram", [Layer("Coat", 2)]
  )
  let guardsman = Self.sheet(
    "Guard",
    [Layer("Helm", 3), Layer("Orders", 5)]
  )

  static func sheet(
    _ name: String,
    _ layers: [Layer]
  ) -> Companion {
    var made = Companion(
      name: name, items: []
    )
    made.layers = layers
    return made
  }

  var save: Save {
    var start = harm.save
    start.party = [bram]
    start.others = [guardsman]
    return start
  }

  /// A blow for `who`.
  func blow(
    _ who: String?,
    _ die: Int? = 8,
    play: Int = 0
  ) -> Blow {
    var made = Blow(what: "a cut", die: die)
    made.who = who
    made.play = play
    return made
  }

  /// `layer` of `who`'s meeting a blow with
  /// `answer`.
  func met(
    _ who: String,
    _ layer: String,
    _ answer: Defense.Answer
  ) -> [Ward] {
    [
      Ward(
        who: who,
        defense: Defense(
          layer: layer, answer: answer
        )
      ),
    ]
  }

  /// The Guardian's answer with that alone.
  func shield(
    _ who: String,
    _ layer: String,
    _ answer: Defense.Answer
  ) -> Guarding {
    Guarding(
      others: met(who, layer, answer)
    )
  }

  /// A turn that ends on `blows`.
  func finish(_ blows: [Blow]) -> Step {
    var ending = harm.ending(
      "Steel.",
      blows.first { $0.who == nil }
    )
    ending.strikes = blows.filter {
      $0.who != nil
    }
    return .finish(ending)
  }

  @MainActor
  func runner(
    _ steps: [Step],
    _ table: any Reviewer,
    _ die: FakeDie
  ) -> TurnRunner {
    TurnRunner(
      narrator: ScriptNarrator(steps),
      reviewer: table,
      store: harm.kit.store,
      cast: die.cast,
      now: TurnKit.still,
      roll: die.roll
    ) { "turn" }
  }

  /// `start` after one turn that ends on
  /// `blows`.
  @MainActor
  func fought(
    _ blows: [Blow],
    _ table: any Reviewer,
    _ die: [Int],
    on start: Save? = nil
  ) async throws -> Save {
    let game = harm.campaign(start ?? save)
    try await runner(
      [finish(blows)], table, FakeDie(die)
    )
    .play("I swing", in: game)
    return try XCTUnwrap(game.save)
  }
}
