@testable import OneVeryLastStory
import XCTest

/// A Keeper with places from a script,
/// keeping what it was asked. `nil` can't
/// be reached (`ReviewDown`); with none
/// left, an answer can't be used. It reads
/// each turn as `read` says.
actor PlaceTable: Reviewer {
  private var places: [[Made]?]
  private var reads: [Review]
  private let gate: Gate?
  private(set) var sites: [Site] = []
  private(set) var requests:
    [ReviewRequest] = []

  init(
    _ places: [[Made]?] = [],
    reads: [Review] = [],
    gate: Gate? = nil
  ) {
    self.places = places
    self.reads = reads
    self.gate = gate
  }

  func review(
    _ request: ReviewRequest
  ) -> Review {
    requests.append(request)
    return reads.isEmpty
      ? .changes([], evidence: "")
      : reads.removeFirst()
  }

  func building(
    _ site: Site
  ) async throws -> [Made] {
    sites.append(site)
    await gate?.pass()
    guard !places.isEmpty else {
      throw Refused.silent("the script")
    }
    guard let made = places.removeFirst()
    else { throw ReviewDown() }
    return made
  }
}

/// What the tests of places share: a crypt
/// with a coffin that hides a ring under its
/// lid, an altar with a trap, a shelf, and a
/// stair.
struct PlaceKit {
  let fight = FightKit()

  static func spot(
    _ name: String,
    _ secrets: [Secret] = [],
    note: String = ""
  ) -> Companion {
    var made = Companion(
      name: name, items: []
    )
    made.note = note
    made.secrets = secrets
    return made
  }

  static let ring = Secret(
    stack: Stack(item: "ring", count: 1),
    target: 12,
    sign: "a clean patch in the dust"
  )

  static let needle = Secret(
    stack: Stack(item: "needle", count: 1),
    target: 15,
    die: 6,
    sign: "a bead of wax"
  )

  static var crypt: Place {
    var coffin = spot("Coffin", [ring])
    coffin.layers = [Layer("Lid", 3)]
    var altar = spot("Altar", [needle])
    altar.items = [
      Stack(item: "candle", count: 2),
    ]
    return Place(
      name: "Crypt",
      look: "Low and cold.",
      spots: [
        coffin,
        altar,
        spot("Shelf", [ring]),
      ],
      exits: [
        Exit(
          sign: "A damp stair", minutes: 3
        ),
      ],
      isFilled: true
    )
  }

  /// The crypt as it's laid out: nothing
  /// hidden yet.
  static var bare: Place {
    var place = crypt
    place.isFilled = false
    for slot in place.spots.indices {
      place.spots[slot].secrets = []
    }
    return place
  }

  static let cave = Place(
    name: "Cave",
    look: "Dripping.",
    spots: [spot("Pool")],
    folk: [
      Newcomer(name: "Hermit", note: "old"),
    ]
  )

  /// The character in `place`, with Bram,
  /// and a guard there.
  func save(
    in place: Place = Self.crypt
  ) throws -> Save {
    try fight.save.applying([
      .place(.laid(place)),
      .place(.settled(place.name)),
    ])
  }

  /// A search of `spot`.
  func search(
    _ spot: String,
    _ action: String = "search",
    by who: String? = nil
  ) -> Step {
    .search(
      Frisk(
        action: action,
        who: spot,
        isSpot: true,
        attempt: Request.Try(
          who: who, label: "Look"
        )
      )
    )
  }

  func go(
    _ goal: String,
    _ action: String = "go"
  ) -> Step {
    .travel(Trip(action: action, goal: goal))
  }

  /// `count` of `item` from `spot` to the
  /// character.
  func taking(
    _ item: String,
    _ spot: String,
    _ count: Int = 1
  ) -> [Effect] {
    [
      .ally(
        spot, .use(item: item, count: count)
      ),
      .add(item: item, count: count),
    ]
  }

  @MainActor
  func runner(
    _ steps: [Step],
    _ table: any Reviewer,
    _ die: [Int] = [],
    harm: [Int] = []
  ) -> TurnRunner {
    var made = fight.runner(
      steps + [fight.finish([])],
      table,
      FakeDie(die)
    )
    made.cast = FakeDie(harm).cast
    return made
  }

  /// Plays `steps` on `save`, ended plainly.
  @MainActor
  func play(
    _ steps: [Step],
    on save: Save,
    _ table: any Reviewer = PlaceTable(),
    _ die: [Int] = [],
    harm: [Int] = []
  ) async throws -> Save {
    let game = fight.harm.campaign(save)
    try await runner(
      steps, table, die, harm: harm
    )
    .play("Go on", in: game)
    return try XCTUnwrap(game.save)
  }
}
