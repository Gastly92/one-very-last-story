@testable import OneVeryLastStory
import XCTest

/// A character always has a layer: the last
/// can't be lost, so someone spared has one
/// left in it.
@MainActor
final class LastLayerTests: XCTestCase {
  private let harm = HarmKit()

  /// The last layer can't be lost, so one
  /// who is spared, even after trying
  /// again, always has one left in it.
  func testSparedKeepsALayer()
    async throws {
    let game = harm.campaign()
    let shed = ["Mail", "Grit"].map {
      Step.stage(
        action: $0,
        effects: [.layer(.lose(layer: $0))]
      )
    }
    let drop = Blow(
      what: "the drop", die: nil
    )
    let runner = harm.runner(
      shed + [
        .finish(harm.ending("Go", drop)),
        .finish(harm.ending("You wake.")),
      ],
      ScriptTable(
        [harm.met(by: "Grit", .die(4))],
        fates: [
          nil,
          Fate(isFinal: false, reason: ""),
        ]
      ),
      FakeDie([])
    )
    do {
      try await runner.play("Go", in: game)
      XCTFail("Played")
    } catch {
      XCTAssertTrue(error is ReviewDown)
    }
    try await runner.resume(game)
    XCTAssertEqual(
      game.save?.layers.map(\.label),
      ["1 of 6"]
    )
    XCTAssertEqual(game.save?.isOver, false)
    XCTAssertEqual(
      game.save?.log[0].mark?.notes,
      [
        "`change` (Grit lost): Grit is the "
          + "last layer: `shield` another "
          + "before it goes",
      ]
    )
  }

  /// A save from before 0.9.0 that lost its
  /// last layer opens with a broken one,
  /// its unfinished turn kept: a blow then
  /// goes to the judge, and one who is
  /// spared has one left.
  func testOldSaveWithNoLayer()
    async throws {
    let old = """
      {"layers":[],"items":[],\
      "intro":["Rain."],"log":[],\
      "scene":0,"suggestions":["Run"],\
      "revision":0,"pending":{"id":"t",\
      "start":0,"message":"Go",\
      "rolls":[],"stages":[]}}
      """
    let save = try JSONDecoder().decode(
      Save.self, from: Data(old.utf8)
    )
    XCTAssertEqual(save.layers.count, 1)
    XCTAssertEqual(save.health, 0)
    let game = harm.campaign(save)
    try await harm.runner(
      [
        .finish(
          harm.ending("Go", harm.arrow)
        ),
        .finish(harm.ending("You wake.")),
      ],
      ScriptTable(
        [harm.met(by: "Grit", .die(4))],
        fates: [
          Fate(isFinal: false, reason: ""),
        ]
      ),
      FakeDie([8, 1])
    )
    .resume(game)
    let next = try XCTUnwrap(game.save)
    XCTAssertEqual(next.intro, ["Rain."])
    XCTAssertEqual(
      next.log.map(\.message), ["Go"]
    )
    XCTAssertEqual(next.health, 1)
    XCTAssertFalse(next.isOver)
  }
}
