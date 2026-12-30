@testable import OneVeryLastStory
import XCTest

/// Turns that take time: needs wear down by
/// the Keeper's minutes and are met by the
/// story, pools come back their own way,
/// and a need left critical does harm.
@MainActor
final class TimeTests: XCTestCase {
  private let kit = TimeKit()
  private let nap = Effect
    .restores("sleep", 20)

  /// Time wears needs down and moves the
  /// clock, with nothing shown.
  func testTimePasses() async throws {
    let next = try await kit.play(
      kit.save(hungry: 470), 30
    )
    XCTAssertEqual(
      next.needs.map(\.since), [500, 30]
    )
    XCTAssertEqual(
      next.upkeep.clock, Upkeep.morning + 30
    )
    XCTAssertTrue(
      next.log[0].effects.isEmpty
    )
    XCTAssertNil(next.upkeep.gone)
  }

  /// A night's sleep ends rested, though it
  /// took eight hours: mana comes back with
  /// it, light at sunrise, and nothing else.
  /// The story shows a need's word, never a
  /// number.
  func testNight() async throws {
    var tired = kit.save(tired: 1000)
    tired.upkeep.clock = 22 * 60
    let next = try await kit.play(
      tired, 480, [nap]
    )
    XCTAssertEqual(next.needs[1].since, 0)
    XCTAssertEqual(
      next.pools.map(\.now), [8, 8, 1, 1]
    )
    XCTAssertEqual(
      next.log[0].effects.map(\.receipt),
      ["Sleep: fine", "Mana +7", "Light +7"]
    )
    XCTAssertEqual(
      next.log[0].mark?.outcome, .agreed
    )
  }

  /// A doze gives a share, rounded up; one
  /// twice in a turn adds up.
  func testDoze() async throws {
    let doze = Effect.restores("Sleep", 5)
    let once = try await kit.play(
      kit.save(tired: 1000), 60, [doze]
    )
    XCTAssertEqual(once.pools[0].now, 3)
    let twice = try await kit.play(
      kit.save(tired: 1000), 60, [doze, doze]
    )
    XCTAssertEqual(twice.pools[0].now, 5)
  }

  /// Weeks in one turn: rested, fed and
  /// refilled. A season has the narrator
  /// look at the skills again, once.
  func testLongTurn() async throws {
    let next = try await kit.play(
      kit.save(hungry: 1440, tired: 1000),
      Upkeep.season
    )
    XCTAssertEqual(
      next.needs.map(\.since), [0, 0]
    )
    XCTAssertEqual(next.pools[0].now, 8)
    XCTAssertNil(next.log[0].hits)
    XCTAssertEqual(
      next.upkeep.gone, Upkeep.season
    )
    let after = try await kit.play(next, 5)
    XCTAssertNil(after.upkeep.gone)
  }

  /// No more time than a century, nor less
  /// than none.
  func testBoundsMinutes() async throws {
    let far = try await kit.play(
      kit.save(), .max
    )
    XCTAssertEqual(
      far.upkeep.clock,
      Upkeep.morning
        + Upkeep.spans.upperBound
    )
    let back = try await kit.play(
      kit.save(), -5
    )
    XCTAssertEqual(
      back.upkeep.clock, Upkeep.morning
    )
  }

  /// The two readings match by where they
  /// leave a need, and by whether a pool
  /// came back.
  func testAgrees() {
    var low = kit.save(hungry: 1400)
    low.pools[3].now = 8
    let meal = Effect.restores("Hunger", 20)
    let agreed: [([Effect], [Effect])] = [
      ([meal], [.restores("hunger", 15)]),
      ([], [.restores("Hunger", 1)]),
      (
        [.restores("Favor", 2)],
        [.restores("favor", 6)]
      ),
      // A potion as well as the sleep.
      (
        [nap, .restores("Mana", 4)],
        [.restores("mana", 2), nap]
      ),
    ]
    for (told, read) in agreed {
      XCTAssertTrue(
        low.agrees(read, with: told)
      )
    }
    let apart: [([Effect], [Effect])] = [
      ([meal], []),
      ([meal], [.restores("Hunger", 3)]),
      ([.restores("Favor", 2)], []),
      ([.restores("Mana", 2)], []),
      // The app sees to the sleep's share.
      ([nap, .restores("Mana", 4)], [nap]),
      // Full before, but drawn on first.
      (
        [
          .power(
            .spend(pool: "Nerve", amount: 1)
          ),
          .restores("Nerve", 1),
        ],
        []
      ),
    ]
    for (told, read) in apart {
      XCTAssertFalse(
        low.agrees(read, with: told)
      )
    }
  }
}
