@testable import OneVeryLastStory
import XCTest

/// When the narrator is given what about a
/// quest, and what the clock does to it.
@MainActor
final class CueTests: XCTestCase {
  private let kit = QuestKit()

  private func cues(
    _ save: Save,
    _ minutes: Int,
    at spot: String? = "cave"
  ) -> [Tip.Kind] {
    save.plot.tips(
      at: kit.view(save, minutes, at: spot)
    )
    .map(\.cue)
  }

  /// Signs two hours before, then what
  /// happens, and only there.
  func testTimes() throws {
    var save = try kit.save(
      taken: true, 200, 260
    )
    for (minutes, cue) in [
      (79, nil), (80, .sign), (199, .sign),
      (200, .scene), (259, .scene),
      (260, nil),
    ] as [(Int, Tip.Kind?)] {
      XCTAssertEqual(
        cues(save, minutes),
        cue.map { [$0] } ?? [],
        "\(minutes)"
      )
    }
    XCTAssertEqual(
      cues(save, 200, at: "crypt"), []
    )
    save.plot.quests[0].isMet = true
    XCTAssertEqual(cues(save, 200), [])
  }

  /// One hook at a time, where it can be
  /// heard, and none while something
  /// happens.
  func testHooks() throws {
    var save = try kit.save()
    save.plot.quests = [
      QuestKit.rumor("a", at: "Inn"),
      QuestKit.rumor("b", at: "Crypt"),
      QuestKit.rumor("c"),
    ]
    func names(_ spot: String) -> [String] {
      save.plot.tips(
        at: kit.view(save, 0, at: spot)
      )
      .map(\.quest.name)
    }
    XCTAssertEqual(names("crypt"), ["b"])
    XCTAssertEqual(names("moor"), ["c"])
    save.plot.quests[1].isHeard = true
    XCTAssertEqual(names("crypt"), ["c"])
    save.plot.quests.append(
      QuestKit.raid(save, 0, 10)
    )
    XCTAssertEqual(
      cues(save, 0), [.scene]
    )
  }

  /// Nobody came: it ends by itself, and the
  /// next turn tells what came of it, once.
  func testLeftAlone() async throws {
    for isTaken in [true, false] {
      let over = try await kit.play(
        [],
        on: try kit.save(taken: isTaken),
        180
      )
      let raid = over.plot.quests[0]
      XCTAssertEqual(raid.stage, .over)
      XCTAssertTrue(raid.isNews)
      XCTAssertTrue(
        try kit.prompt(over).contains("""
          News, The cave raid: \
          The pearl is gone.
          """)
      )
      XCTAssertEqual(
        over.quests.map(\.id),
        isTaken ? [.active] : []
      )
      let told = try await kit.play(
        [], on: over
      )
      XCTAssertFalse(
        told.plot.quests[0].isNews
      )
      XCTAssertEqual(
        told.quests.map(\.id),
        isTaken ? [.over] : []
      )
    }
  }

  /// It happens around someone who stayed
  /// there, however long the turn; taken, it
  /// goes on while they're there, and ends
  /// without them once they leave.
  func testStayed() async throws {
    var start = try kit.save()
    start.world.lay(PlaceKit.cave)
    try start.world.arrive("Cave")
    let slept = try await kit.play(
      [], on: start, 600
    )
    XCTAssertEqual(
      slept.plot.quests[0].stage, .open
    )
    XCTAssertTrue(
      try kit.prompt(slept).contains(
        "Happening here, now, "
          + "The cave raid: Boats land."
      )
    )
    let helped = try await kit.play(
      [
        .stage(
          action: "help",
          effects: [
            .quest(.take("The cave raid")),
          ]
        ),
      ],
      on: slept,
      300
    )
    XCTAssertEqual(
      helped.plot.quests[0].stage, .active
    )
    let fled = try await kit.play(
      [kit.place.go("Crypt")],
      on: helped,
      10
    )
    XCTAssertEqual(
      fled.plot.quests[0].stage, .over
    )
    let idle = try await kit.play(
      [], on: slept, 300
    )
    XCTAssertEqual(
      idle.plot.quests[0].stage, .over
    )
  }

  /// Coming too late isn't being there.
  func testTooLate() async throws {
    let late = try await kit.play(
      [kit.place.go("Cave")],
      on: try kit.save(taken: true, 0, 60),
      places: [[Made(place: PlaceKit.cave)]]
    )
    XCTAssertEqual(
      late.world.here?.name, "Cave"
    )
    XCTAssertEqual(
      late.plot.quests[0].stage, .over
    )
  }

  /// With nothing set to happen, they only
  /// have to be there before its time is up.
  func testDeadline() async throws {
    var start = try kit.save(
      taken: true, 0, 120
    )
    start.plot.quests[0].scene = ""
    let there = try await kit.play(
      [kit.place.go("Cave")],
      on: start,
      200,
      places: [[Made(place: PlaceKit.cave)]]
    )
    XCTAssertEqual(
      there.plot.quests[0].stage, .active
    )
  }
}
