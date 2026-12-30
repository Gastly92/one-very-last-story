@testable import OneVeryLastStory
import XCTest

/// What a need takes off a roll, and the
/// turns whose time still counts.
final class StrainTests: XCTestCase {
  /// A roll leans on a strength less what a
  /// need takes off it; a companion's is
  /// their own.
  func testRollIsWeighed() throws {
    var low = Save.start()
    low.upkeep.needs = [
      Need(
        name: "Hunger",
        lasts: 480,
        words: ["a", "b", "c"],
        weighs: ["Nerve"],
        since: 500
      ),
    ]
    let nerve = Trait(
      name: "Nerve",
      kind: .skill,
      note: "",
      bonus: 3
    )
    low.traits = [nerve]
    low.party = [
      Companion(
        name: "Bram",
        items: [],
        traits: [nerve]
      ),
    ]
    let own = try low.backing(
      Request.Try(
        label: "Hold", strength: "nerve"
      )
    )
    XCTAssertEqual(own.skill?.bonus, 1)
    let theirs = try low.backing(
      Request.Try(
        who: "Bram",
        label: "Hold",
        strength: "Nerve"
      )
    )
    XCTAssertEqual(theirs.skill?.bonus, 3)
  }

  /// Turns no review could read come up
  /// again at the next, for their time.
  func testUntimed() {
    func entry(
      _ text: String,
      _ outcome: Mark.Outcome,
      gist: String? = nil
    ) -> Entry {
      Entry(
        id: text,
        message: "",
        rolls: [],
        text: [text],
        effects: [],
        gist: gist,
        mark: Mark(
          outcome: outcome,
          questions: 0,
          refused: 0,
          waited: Wait()
        )
      )
    }
    var save = Save.start()
    save.log = [
      entry("a", .unread),
      entry("b", .agreed),
      entry("c", .unread),
      entry("d", .unread, gist: "Short."),
    ]
    XCTAssertEqual(
      save.untimed, ["c", "Short."]
    )
    save.log.append(entry("e", .lapsed))
    XCTAssertEqual(save.untimed, [])
  }
}
