@testable import OneVeryLastStory
import XCTest

/// What a pool ends the turn with, when it
/// comes back with a need and the turn also
/// says it was refilled. Mana starts at 1
/// of 8; a doze gives 2.
@MainActor
final class RefillTests: XCTestCase {
  private let kit = TimeKit()
  private let doze = Effect
    .restores("Sleep", 5)
  private let mana = Effect
    .restores("Mana", 4)

  /// Restores far past whole add up to
  /// whole, and a name with spaces still
  /// counts, so a saved turn can finish.
  func testHugeRestores() async throws {
    let next = try await kit.play(
      kit.save(tired: 1000),
      60,
      [
        .restores("Sleep", 1),
        .restores(" SLEEP ", .max),
        .restores("Sleep", .max),
      ]
    )
    XCTAssertEqual(next.pools[0].now, 8)
    XCTAssertEqual(next.needs[1].since, 0)
    XCTAssertNil(next.pending)
    let spaced = try await kit.play(
      kit.save(tired: 1000),
      60,
      [.restores(" sleep ", 5)]
    )
    XCTAssertEqual(spaced.pools[0].now, 3)
  }

  /// The narrator refills it for the doze
  /// too; the Keeper read only the doze, so
  /// the judge settles it.
  func testNotTwice() async throws {
    let next = try await kit.play(
      kit.save(tired: 1000),
      60,
      [doze, mana],
      table: ScriptTable(
        read: .changes(
          [doze], evidence: "", minutes: 60
        ),
        ruling: .review
      )
    )
    XCTAssertEqual(next.pools[0].now, 3)
    XCTAssertEqual(
      next.log[0].mark?.outcome, .review
    )
  }

  /// A potion the Keeper read as well adds
  /// to what the doze gives.
  func testBothRead() async throws {
    let next = try await kit.play(
      kit.save(tired: 1000), 60, [doze, mana]
    )
    XCTAssertEqual(next.pools[0].now, 7)
    XCTAssertEqual(
      next.log[0].mark?.outcome, .agreed
    )
  }
}
