@testable import OneVeryLastStory
import XCTest

/// Everyone who has a say once a turn is
/// told, from a script, keeping what each
/// was asked. The review always reads the
/// same; `nil` can't be reached
/// (`ReviewDown`), and with no answer left
/// the Guardian's or the judge's can't be
/// used.
actor ScriptTable: Reviewer {
  private let read: Review
  private let ruling: Ruling
  private var guards: [Guarding?]
  private var fates: [Fate?]
  private(set) var requests:
    [ReviewRequest] = []
  private(set) var perils: [Peril] = []
  private(set) var trials: [Trial] = []

  init(
    _ guards: [Guarding?] = [],
    fates: [Fate?] = [],
    read: Review = .changes(
      [], evidence: ""
    ),
    ruling: Ruling = .narrator
  ) {
    self.guards = guards
    self.fates = fates
    self.read = read
    self.ruling = ruling
  }

  func review(
    _ request: ReviewRequest
  ) -> Review {
    requests.append(request)
    return read
  }

  func judge(_: Dispute) -> Ruling {
    ruling
  }

  func guarding(
    _ peril: Peril
  ) throws -> Guarding {
    perils.append(peril)
    return try Self.next(&guards)
  }

  func sentence(
    _ trial: Trial
  ) throws -> Fate {
    trials.append(trial)
    return try Self.next(&fates)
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
}

/// What the tests of harm share: a
/// character in mail over grit, and an
/// arrow.
struct HarmKit {
  let kit = TurnKit()
  let arrow = Blow(
    what: "an arrow", die: 8
  )
  let chill = Condition(
    name: "Chill",
    die: 4,
    every: 10,
    ends: "a fire"
  )

  var save: Save {
    var start = Save.start()
    start.layers = [
      Layer("Mail", 4), Layer("Grit", 6),
    ]
    return start
  }

  /// A turn's end with `blow`.
  func ending(
    _ text: String = "It flies.",
    _ blow: Blow? = nil,
    next: [String] = ["Run"]
  ) -> Ending {
    Ending(
      text: [text],
      suggestions: next,
      scene: 0,
      gist: text,
      met: [
        Figure(
          name: text, kind: .thing, note: ""
        ),
      ],
      blow: blow
    )
  }

  /// `layer` meeting a blow with `answer`.
  func met(
    by layer: String,
    _ answer: Defense.Answer,
    stops: [Guarding.Stop] = []
  ) -> Guarding {
    Guarding(
      defense: Defense(
        layer: layer, answer: answer
      ),
      stops: stops,
      plea: "They were brave."
    )
  }

  @MainActor
  func campaign(
    _ start: Save? = nil
  ) -> Campaign {
    let game = Campaign.sample(
      at: .distantPast
    )
    game.keep(start ?? save)
    return game
  }

  @MainActor
  func runner(
    _ steps: [Step],
    _ table: ScriptTable,
    _ die: FakeDie,
    fixes: [Correction] = []
  ) -> TurnRunner {
    TurnRunner(
      narrator: ScriptNarrator(
        steps, fixes: fixes
      ),
      reviewer: table,
      store: kit.store,
      cast: die.cast,
      now: TurnKit.still,
      roll: die.roll
    ) { "turn" }
  }
}
