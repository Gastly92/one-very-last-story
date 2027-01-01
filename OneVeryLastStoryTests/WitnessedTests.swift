@testable import OneVeryLastStory
import XCTest

/// What the character knows of a quest is
/// what reached them, and no more.
@MainActor
final class WitnessedTests: XCTestCase {
  private let kit = QuestKit()

  private let take = Step.stage(
    action: "help",
    effects: [
      .quest(.take("The cave raid")),
    ]
  )

  /// In the cave, the raid on now, which
  /// could only be heard of at the inn.
  private func caught() throws -> Save {
    var save = try kit.save(
      taken: false, 0, 60
    )
    save.plot.quests[0].haunt = "Inn"
    save.world.lay(PlaceKit.cave)
    try save.world.arrive("Cave")
    return save
  }

  /// Walking into it tells what's seen, not
  /// who asks elsewhere, or until when.
  func testSceneFirst() async throws {
    let start = try caught()
    let prompt = try kit.prompt(start, [
      .quest(.take("The cave raid")),
    ])
    XCTAssertTrue(
      prompt.contains("""
        They're on:
        The cave raid: Boats land. At Cave.

        """)
    )
    XCTAssertFalse(prompt.contains("Tam"))
    let save = try await kit.play(
      [take], on: start, 5
    )
    let row = save.quests.first?
      .quests.first
    XCTAssertEqual(
      row?.notes, ["Boats land."]
    )
    XCTAssertNil(row?.giver)
    XCTAssertNil(row?.time)
    XCTAssertFalse(
      try kit.prompt(save).contains("Tam")
    )
    XCTAssertFalse(save.isPressed)
  }

  /// Heard and taken in one turn, all of it
  /// is known, in the order it came.
  func testHookFirst() async throws {
    let learn = Step.stage(
      action: "ask",
      effects: [
        .quest(
          .learn(
            "The cave raid", "Two boats."
          )
        ),
      ]
    )
    let save = try await kit.play(
      [take, learn], on: try kit.save()
    )
    let row = save.quests.first?
      .quests.first
    XCTAssertEqual(
      row?.notes,
      ["Tam asks for help.", "Two boats."]
    )
    XCTAssertEqual(row?.giver, "Old Tam")
    XCTAssertEqual(
      row?.time, "Starts in 2 hours"
    )
  }

  /// Someone who came before it began, and
  /// stayed past its end in the same turn,
  /// is there for it; someone who came after
  /// it isn't.
  func testArrivedEarly() async throws {
    for (from, stage) in [
      (100, .open), (10, .over),
    ] as [(Int, Quest.Stage)] {
      let save = try await kit.play(
        [kit.place.go("Cave")],
        on: try kit.save(
          taken: false, from, from + 50
        ),
        200,
        places: [
          [Made(place: PlaceKit.cave)],
        ]
      )
      XCTAssertEqual(
        save.plot.quests[0].stage, stage
      )
      XCTAssertEqual(
        try kit.prompt(save).contains(
          "Happening here, now"
        ),
        stage == .open
      )
    }
  }

  /// Someone else who comes while it goes on
  /// sees it for the first time; once its
  /// time is up, it isn't there any more.
  func testHeirSees() throws {
    var save = try caught()
    save.plot.quests[0].hook = ""
    save.plot.quests[0].isMet = true
    save.plot.forget()
    func cues(_ minutes: Int) -> [Tip.Kind] {
      save.plot.tips(
        at: kit.view(save, minutes)
      )
      .map(\.cue)
    }
    XCTAssertEqual(cues(30), [.scene])
    XCTAssertEqual(cues(60), [])
  }
}
