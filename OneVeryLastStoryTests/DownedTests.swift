@testable import OneVeryLastStory
import XCTest

/// The story says who is out of the fight:
/// dead, if the character can tell.
@MainActor
final class DownedTests: XCTestCase {
  private let kit = FightKit()

  private func fought(
    _ who: String,
    _ end: Blow.End?
  ) async throws -> Save {
    var blow = kit.blow(who, 8)
    blow.end = end
    var start = kit.save
    start.others[0].layers = [
      Layer("Helm", 1),
    ]
    start.party[0].layers = [
      Layer("Coat", 1),
    ]
    let layer = who == "Guard"
      ? "Helm" : "Coat"
    return try await kit.fought(
      [blow],
      FightTable(
        wards: [
          kit.met("Guard", "Helm", .die(4)),
        ],
        guards: [
          kit.shield(who, layer, .die(4)),
        ]
      ),
      [8, 1],
      on: start
    )
  }

  /// A foe who falls has a line under the
  /// turn, once.
  func testFoe() async throws {
    for (end, words) in [
      (Blow.End.death, "Guard: dead"),
      (nil, "Guard: down"),
    ] {
      let save = try await fought(
        "Guard", end
      )
      XCTAssertEqual(
        save.log[0].downed?.map(\.summary),
        [words]
      )
      let line = try XCTUnwrap(
        save.story.first {
          $0.text == words
        }
      )
      XCTAssertEqual(
        line.card?.title, "Guard"
      )
      XCTAssertEqual(
        line.card?.verdict,
        end == nil ? "Down" : "Dead"
      )
      XCTAssertNil(
        save.downed(
          since: save, by: kit.harm.ending()
        )
      )
    }
  }

  /// Someone with the character is down: the
  /// story tells if it's worse.
  func testFriend() async throws {
    let save = try await fought(
      "Bram", .death
    )
    XCTAssertEqual(
      save.log[0].downed?.map(\.summary),
      ["Bram: down"]
    )
  }

  /// The narrator says whether a blow would
  /// kill, for anyone but the character.
  func testCalls() throws {
    for who in ["Guard", nil] {
      var blow = Blow(what: "a cut", die: 6)
      blow.who = who
      blow.end = .death
      XCTAssertEqual(
        try ToolBlow(blow).blow(nil)?.kills,
        who != nil
      )
    }
  }
}
