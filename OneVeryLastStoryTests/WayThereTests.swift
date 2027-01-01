@testable import OneVeryLastStory
import XCTest

/// How long the way to a place takes, and
/// what a turn does about quests.
@MainActor
final class WayThereTests: XCTestCase {
  private let kit = QuestKit()

  private func ride(
    _ goal: String,
    _ pace: Int
  ) -> Step {
    .travel(
      Trip(
        action: "go", goal: goal, pace: pace
      )
    )
  }

  /// A walk takes what it takes, whatever
  /// the Keeper made of the turn; a horse is
  /// faster. The quest's place has its name,
  /// and what happens there is told.
  func testDistance() async throws {
    let start = try kit.save()
    var bay = PlaceKit.cave
    bay.name = "The bay"
    for (pace, minutes) in [
      (1, 90), (4, 23),
    ] {
      let save = try await kit.play(
        [ride("cave", pace)],
        on: start,
        5,
        places: [[Made(place: bay)]]
      )
      XCTAssertEqual(
        save.upkeep.clock
          - start.upkeep.clock,
        minutes
      )
      XCTAssertEqual(
        save.world.here?.key, "cave"
      )
    }
  }

  /// The Keeper's own word on how far it
  /// is, for anywhere else; then by the
  /// ways they know, the shortest one.
  func testBack() async throws {
    let start = try kit.place.save()
    var moor = PlaceKit.cave
    moor.name = "Moor"
    moor.away = 40
    let there = try await kit.play(
      [kit.place.go("the moor")],
      on: start,
      places: [[Made(place: moor)]]
    )
    XCTAssertEqual(
      there.upkeep.clock
        - start.upkeep.clock,
      40
    )
    var world = World()
    world.lay(
      Place(
        name: "A",
        look: "",
        exits: [
          Exit(
            sign: "x", minutes: 9, goal: "C"
          ),
          Exit(
            sign: "y", minutes: 2, goal: "B"
          ),
          Exit(sign: "z"),
        ]
      )
    )
    world.lay(
      Place(
        name: "B",
        look: "",
        exits: [
          Exit(
            sign: "x", minutes: 3, goal: "C"
          ),
        ]
      )
    )
    XCTAssertNil(world.walk(to: "C"))
    try world.arrive("A")
    XCTAssertEqual(world.walk(to: "c"), 5)
    XCTAssertNil(world.walk(to: "D"))
  }

  /// A quest's place that's made already,
  /// though never seen, is found by whoever
  /// was told of it.
  func testToldOf() async throws {
    var start = try kit.save(taken: true)
    start.world.lay(PlaceKit.cave)
    let save = try await kit.play(
      [kit.place.go("Cave")], on: start
    )
    XCTAssertEqual(
      save.world.here?.name, "Cave"
    )
    XCTAssertEqual(
      save.world.places.count, 2
    )
  }

  /// What the narrator hears of each.
  func testPrompt() throws {
    var save = try kit.save()
    save.plot.quests += [
      QuestKit.rumor("b"),
      QuestKit.rumor("c"),
      QuestKit.rumor("d"),
    ]
    save.plot.quests[2].isHeard = true
    save.plot.quests[2].notes = [
      "Talk of c.",
    ]
    save.plot.quests[3].stage = .dropped
    let first = try kit.prompt(save)
    for line in [
      "Could reach them, The cave raid "
        + "(from Old Tam): "
        + "Tam asks for help.",
      "Heard of, not taken:\nc: Talk of c.",
      "Let go:\nd",
    ] {
      XCTAssertTrue(
        first.contains(line), line
      )
    }
    XCTAssertFalse(
      first.contains("Talk of b.")
    )
    XCTAssertFalse(first.contains("pearl"))
    let taken = try kit.prompt(save, [
      .quest(.take("The cave raid")),
    ])
    XCTAssertTrue(
      taken.contains("""
        They're on:
        The cave raid: Tam asks for help. \
        Asked by Old Tam. At Cave. \
        90 min on foot. From
        """)
    )
    XCTAssertFalse(
      taken.contains(
        "reach them, The cave raid"
      )
    )
    let calm = try kit.prompt(
      try kit.place.save()
    )
    XCTAssertTrue(
      calm.contains("Quests: none")
    )
  }

  /// On the way there, the narrator is told
  /// what it sees of it when they arrive.
  func testSign() throws {
    var save = try kit.save()
    save.world.lay(PlaceKit.cave)
    let prompt = try kit.prompt(save, [
      .place(.went("Cave", minutes: 90)),
    ])
    XCTAssertTrue(
      prompt.contains(
        "A sign here, now: The gulls"
      )
    )
  }

  /// What they did about a quest stands when
  /// the check disputes the rest, and a
  /// quest the app doesn't list is refused.
  func testStands() async throws {
    let game = kit.place.fight.harm
      .campaign(try kit.save())
    let change = Step.stage(
      action: "help",
      effects: [
        .quest(.take("The cave raid")),
        .gainGold(3),
      ]
    )
    let wrong = Step.stage(
      action: "no",
      effects: [.quest(.take("Nothing"))]
    )
    let table = QuestTable(reads: [
      .changes([], evidence: "No gold."),
      .changes([], evidence: "No gold."),
    ])
    try await kit.place.runner(
      [wrong, change], table
    )
    .play("Help", in: game)
    let save = try XCTUnwrap(game.save)
    XCTAssertEqual(
      save.plot.quests[0].stage, .active
    )
    XCTAssertEqual(
      save.log[0].mark?.refused, 1
    )
    XCTAssertTrue(
      save.log[0].effects.contains(
        .quest(.take("The cave raid"))
      )
    )
  }
}
