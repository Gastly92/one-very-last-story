@testable import OneVeryLastStory
import XCTest

/// A Joker and a Guardian from a script,
/// keeping what each was asked. `nil` can't
/// be reached (`ReviewDown`); with none
/// left, an answer can't be used. Its judge
/// gives `fates`, or none that can be used.
actor JokerTable: Reviewer {
  /// What the Joker answers.
  enum Answer: Sendable {
    case prank(Prank?)
    case down
  }

  private var pranks: [Answer]
  private var pleas: [String?]
  private var jests: [Jest?]
  private var fates: [Fate?]
  private let gate: Gate?
  private(set) var antics: [Antic] = []
  private(set) var plights: [Plight] = []
  private(set) var trials: [Trial] = []
  private(set) var hearings = 0
  private(set) var sites: [Site] = []

  init(
    _ pranks: [Answer] = [],
    pleas: [String?] = [],
    jests: [Jest?] = [],
    fates: [Fate?] = [],
    gate: Gate? = nil
  ) {
    self.pranks = pranks
    self.pleas = pleas
    self.jests = jests
    self.fates = fates
    self.gate = gate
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

  func review(_: ReviewRequest) -> Review {
    .changes([], evidence: "")
  }

  func building(_ site: Site) -> [Made] {
    sites.append(site)
    return Sample.places(site)
  }

  func pleading(
    _ plight: Plight
  ) throws -> String {
    plights.append(plight)
    return try Self.next(&pleas)
  }

  func stirring(
    _ antic: Antic
  ) async throws -> Prank? {
    antics.append(antic)
    await gate?.pass()
    guard !pranks.isEmpty else {
      throw Refused.silent("the script")
    }
    switch pranks.removeFirst() {
    case .prank(let prank):
      return prank
    case .down:
      throw ReviewDown()
    }
  }

  func jesting(
    _: Trial
  ) async throws -> Jest {
    hearings += 1
    await gate?.pass()
    return try Self.next(&jests)
  }

  func sentence(
    _ trial: Trial
  ) throws -> Fate {
    trials.append(trial)
    return try Self.next(&fates)
  }
}

/// What the tests of the Joker share: the
/// crypt, with a shelf no one has gone
/// through, after a few turns.
struct JokerKit {
  let place = PlaceKit()

  let bell = Prank(
    act: .event, notice: "A bell tolls."
  )
  let light = Prank(
    act: .way(
      Exit(
        sign: "A faint light",
        minutes: 20,
        truth: "Wolf hunters."
      )
    )
  )

  /// A turn with `rolls`, and nothing
  /// gained but by `effects`.
  func entry(
    _ effects: [Effect] = [],
    rolls: [Roll] = []
  ) -> Entry {
    Entry(
      id: "e",
      message: "On",
      rolls: rolls,
      text: ["On it goes."],
      effects: effects
    )
  }

  let roll = Roll(
    action: "a",
    label: "Try",
    target: 10,
    result: 9,
    after: 0
  )

  /// In the crypt after five turns with
  /// dice, something gained in the last.
  func save() throws -> Save {
    var save = try place.save()
    save.log = (1...5).map { _ in
      entry(rolls: [roll])
    }
    save.log[4].effects = [.gainGold(1)]
    save.revision = 5
    return save
  }

  /// `item` hidden in `spot` of `place`.
  func hiding(
    _ item: String,
    _ spot: String = "Altar",
    of place: String = "Crypt",
    notice: String = ""
  ) -> Prank {
    Prank(
      act: .thing(
        Plant(
          place: place,
          spot: spot,
          secret: Secret(
            stack: Stack(
              item: item, count: 1
            ),
            target: 12
          )
        )
      ),
      notice: notice
    )
  }

  /// An antidote hidden in the altar, which
  /// a careful look shows as `sign`, and
  /// whoever finds it reads `note`.
  func antidote(
    sign: String,
    note: String = ""
  ) -> Prank {
    var stack = Stack(
      item: "antidote", count: 1
    )
    stack.note = note
    return Prank(
      act: .thing(
        Plant(
          place: "Crypt",
          spot: "Altar",
          secret: Secret(
            stack: stack,
            target: 15,
            sign: sign
          )
        )
      )
    )
  }

  @MainActor
  func runner(
    _ table: JokerTable,
    _ prank: Int = 1,
    _ steps: [Step] = []
  ) -> TurnRunner {
    var made = place.runner(steps, table)
    made.prank = { prank }
    return made
  }
}

extension LivesKit {
  /// The ferryman, for one flower less and a
  /// worse price.
  var offer: Way {
    var dark = way
    dark.how = "Swear to the Drowned King."
    dark.things = [
      Stack(item: "Moonflower", count: 1),
    ]
    dark.mark = "His"
    dark.weakens = ""
    return dark
  }
}
