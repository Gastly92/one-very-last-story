@testable import OneVeryLastStory
import XCTest

/// What each change to a layer counts as.
@MainActor
final class CoverTests: XCTestCase {
  private let covers: [Cover] = [
    .hurt(layer: "Grit", amount: 2),
    .gain(layer: "Ward", amount: 4),
    .lose(layer: "Mail"),
    .heal(layer: "Grit", amount: 1),
  ]

  /// Harm and mending count for the
  /// review; a layer gained or lost is
  /// the narrator's.
  func testCounts() {
    let effects = covers.map(Effect.layer)
    XCTAssertEqual(
      covers.map(\.kind),
      ["hurt", "shield", "shed", "heal"]
    )
    XCTAssertEqual(
      effects.map(\.counts),
      [true, false, false, true]
    )
    XCTAssertEqual(
      effects.map(\.reshapes),
      [false, true, true, false]
    )
    XCTAssertEqual(
      effects.map(\.isGain),
      [false, true, false, false]
    )
    XCTAssertEqual(
      effects.map(\.wounds),
      [true, false, false, true]
    )
    let plain: [Effect] = [
      .hurt(1), .heal(1),
      .add(item: "gold", count: 1),
    ]
    XCTAssertEqual(
      plain.map(\.wounds),
      [true, true, false]
    )
    XCTAssertEqual(
      plain.map(\.reshapes),
      [false, false, false]
    )
    XCTAssertEqual(
      plain.map(\.isGain),
      [false, false, false]
    )
  }
}
