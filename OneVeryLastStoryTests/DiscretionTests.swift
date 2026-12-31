@testable import OneVeryLastStory
import XCTest

/// Who sees what's hidden, and that nothing
/// said of a turn gives it away.
@MainActor
final class DiscretionTests: XCTestCase {
  private let kit = SearchKit()

  private var request: ReviewRequest {
    Pending(
      id: "t", start: 0, message: "I look"
    )
    .asking(
      Ending(
        text: ["You search during the day."],
        suggestions: [],
        scene: 0
      ),
      kit.save
    )
  }

  /// The Keeper and the judge see what's
  /// hidden; the narrator doesn't.
  func testWhoSees() throws {
    let turn = request
    let line = "Hidden: Stair guard: "
      + "brass key ×1 (in his boot)"
    XCTAssertTrue(
      ChatGPT.reading(turn).contains(line)
    )
    XCTAssertTrue(
      try ChatGPT.disagreement(
        Dispute(
          turn: turn,
          told: [],
          read: [],
          evidence: ""
        )
      )
      .contains(line)
    )
    XCTAssertTrue(
      ChatGPT.wanted(
        Casting(save: kit.save, people: [])
      )
      .contains(
        "Hidden on them: Stair guard: brass"
      )
    )
    XCTAssertEqual(
      ChatGPT.hidden([]), "none"
    )
    XCTAssertFalse(
      ChatGPT.sheet(kit.save)
        .names("brass key")
    )
  }

  /// A question, change or way back that
  /// names what's hidden can't be used, and
  /// is left out if it comes again;
  /// evidence is told plainly instead.
  func testDiscreet() {
    let turn = request
    let way = Way(
      how: "Get the Brass Key",
      minutes: 60,
      mark: "A scar"
    )
    let bad: [Review] = [
      .unclear("Did you take brass keys?"),
      .changes(
        [.add(item: "brass key", count: 1)],
        evidence: ""
      ),
      .changes(
        [],
        evidence: "",
        asides: Asides(way: way)
      ),
    ]
    for review in bad {
      XCTAssertEqual(
        turn.problem(with: review),
        "the review: it said more than it "
          + "may"
      )
    }
    XCTAssertNil(turn.discreet(bad[0]))
    for review in bad.dropFirst() {
      XCTAssertEqual(
        turn.discreet(review),
        .changes([], evidence: "")
      )
    }
    XCTAssertEqual(
      turn.discreet(
        .changes(
          [], evidence: "The brass key stays"
        )
      ),
      .changes(
        [], evidence: ReviewRequest.discreet
      )
    )
  }

  /// What names nothing hidden stays as it
  /// is, and so does a thing seen elsewhere
  /// or named in the turn.
  func testPlain() {
    var turn = request
    let plain: [Review] = [
      .unclear("Which door?"),
      .changes(
        [.add(item: "pear", count: 1)],
        evidence: "a pear",
        minutes: 5,
        asides: Asides(
          way: Way(
            how: "Rest",
            minutes: 60,
            mark: "A scar"
          )
        )
      ),
    ]
    for review in plain {
      XCTAssertNil(
        turn.problem(with: review)
      )
      XCTAssertEqual(
        turn.discreet(review), review
      )
    }
    turn = ReviewRequest(
      message: "I grab the brass key",
      layers: [],
      items: [],
      rolls: [],
      text: [],
      answers: [],
      others: kit.save.others
    )
    let taken = Review.changes(
      [.add(item: "brass key", count: 1)],
      evidence: ""
    )
    XCTAssertEqual(
      turn.discreet(taken), taken
    )
  }

  /// A name is found by its start, in any
  /// case, not as the end of another word.
  func testNames() {
    XCTAssertTrue("Two Rings.".names("ring"))
    XCTAssertTrue(
      "during a ring".names("ring")
    )
    XCTAssertFalse("during".names("ring"))
    XCTAssertFalse("ring".names(" "))
    XCTAssertTrue("拿走钥匙".names("钥匙"))
  }
}
