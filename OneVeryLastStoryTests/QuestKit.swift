@testable import OneVeryLastStory
import XCTest

/// A Keeper with quests and places from a
/// script, which reads turns as `reads` say.
/// `nil` can't be reached (`ReviewDown`);
/// with none left, an answer can't be used.
actor QuestTable: Reviewer {
  private var plots: [[Quest]?]
  private var places: [[Made]]
  private var reads: [Review]
  private let gate: Gate?
  private(set) var asked = 0

  init(
    _ plots: [[Quest]?] = [],
    places: [[Made]] = [],
    reads: [Review] = [],
    gate: Gate? = nil
  ) {
    self.plots = plots
    self.places = places
    self.reads = reads
    self.gate = gate
  }

  func review(_: ReviewRequest) -> Review {
    reads.isEmpty
      ? .changes([], evidence: "")
      : reads.removeFirst()
  }

  func building(_: Site) -> [Made] {
    places.isEmpty
      ? [] : places.removeFirst()
  }

  func stirring(_: Antic) -> Prank? { nil }

  func plotting(
    _: Save
  ) async throws -> [Quest] {
    asked += 1
    await gate?.pass()
    guard !plots.isEmpty else {
      throw Refused.silent("the script")
    }
    guard let made = plots.removeFirst()
    else { throw ReviewDown() }
    return made
  }
}

/// What the tests of quests share: a robbery
/// at the cave, two to three hours from now,
/// which anyone in the crypt can hear of.
struct QuestKit {
  let place = PlaceKit()

  static var raid: Quest {
    var made = Quest(
      name: "The cave raid",
      truth: "Smugglers want the pearl."
    )
    made.giver = "Old Tam"
    made.hook = "Tam asks for help."
    made.site = Quest.Site(
      place: "Cave",
      isKnown: true,
      minutes: 90,
      origin: "crypt"
    )
    made.sign = "The gulls are gone."
    made.scene = "Boats land."
    made.ending = "The pearl is gone."
    return made
  }

  /// `raid`, from `from` to `until` minutes
  /// after the clock of `save`.
  static func raid(
    _ save: Save,
    _ from: Int = 120,
    _ until: Int = 180
  ) -> Quest {
    let now = save.upkeep.clock
    var made = raid
    made.span = Quest.Span(
      from: now + from,
      until: now + until,
      isKnown: true
    )
    return made
  }

  /// One with only a hook.
  static func rumor(
    _ name: String,
    at haunt: String? = nil
  ) -> Quest {
    var made = Quest(name: name, truth: "T")
    made.hook = "Talk of \(name)."
    made.haunt = haunt
    return made
  }

  /// In the crypt, the raid to come, heard
  /// of and taken if `isTaken`.
  func save(
    taken isTaken: Bool = false,
    _ from: Int = 120,
    _ until: Int = 180
  ) throws -> Save {
    var save = try place.save()
    save.plot.quests = [
      Self.raid(save, from, until),
    ]
    guard isTaken else {
      return save
    }
    save.plot.tell(
      [
        Tip(
          quest: save.plot.quests[0],
          cue: .hook
        ),
      ],
      at: []
    )
    return try save.applying([
      .quest(.take("the cave raid")),
    ])
  }

  func view(
    _ save: Save,
    _ minutes: Int,
    at spot: String? = "cave"
  ) -> Vantage {
    Vantage(
      spot: spot,
      clock: save.upkeep.clock + minutes
    )
  }

  @MainActor
  func prompt(
    _ save: Save,
    _ effects: [Effect] = []
  ) throws -> String {
    var pending = Pending(
      id: "t", start: 0, message: "Go"
    )
    pending.stages = [
      Stage(action: "a", effects: effects),
    ]
    return ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: pending,
        staged: try save.applying(effects),
        telling: Telling()
      )
    )
  }

  /// A check that took `minutes`.
  static func took(
    _ minutes: Int
  ) -> Review {
    .changes(
      [], evidence: "", minutes: minutes
    )
  }

  @MainActor
  func play(
    _ steps: [Step],
    on save: Save,
    _ minutes: Int = 0,
    places: [[Made]] = []
  ) async throws -> Save {
    try await place.play(
      steps,
      on: save,
      QuestTable(
        places: places,
        reads: [Self.took(minutes)]
      )
    )
  }
}
