@testable import OneVeryLastStory
import SwiftData
import XCTest

/// A story can be deleted from the list
/// while its turn is played.
@MainActor
final class GoneTests: XCTestCase {
  private let kit = DeskKit()

  /// The turn stops, and nothing of the
  /// story is read or written any more.
  func testDeletedMidTurn() async throws {
    let store = try AppStore.open(
      ModelConfiguration(
        isStoredInMemoryOnly: true
      )
    )
    let context = store.mainContext
    let game = Campaign.sample(at: .now)
    context.insert(game)
    try context.save()
    let desk = kit.desk()
    let play = desk.turn(of: game)
    let gate = Gate()
    play.draft = "Wait"
    play.send(
      with: kit.runner(
        GateNarrator(
          step: kit.ending, gate: gate
        )
      )
    )
    await gate.reached()
    desk.close(game)
    context.delete(game)
    try context.save()
    await gate.open()
    await play.work?.value
    play.draft = "More"
    XCTAssertNotNil(play.problem)
    XCTAssertEqual(play.step, .readying)
    XCTAssertNil(game.save)
  }
}
