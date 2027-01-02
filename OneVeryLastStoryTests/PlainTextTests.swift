@testable import OneVeryLastStory
import XCTest

/// The story is plain text, and what's
/// noticed reads as sentences.
final class PlainTextTests: XCTestCase {
  /// Marks for bold and italics go, in a
  /// telling still being written too; a lone
  /// asterisk stays.
  func testUnmarked() {
    let kept = [
      "**Main Street** is *very* still.":
        "Main Street is very still.",
      "To the **Nor": "To the Nor",
      "*A*": "A",
      "2 * 3 * 4": "2 * 3 * 4",
      "A note*": "A note*",
    ]
    for (text, plain) in kept {
      XCTAssertEqual(text.unmarked, plain)
      XCTAssertEqual(
        text.paragraphs, [plain]
      )
    }
  }

  /// Older turns show without them as well;
  /// what the player typed stays.
  func testStory() {
    var save = Save.start()
    save.intro = ["The **Crypt**."]
    save.log = [
      Entry(
        id: "a",
        message: "I **run**",
        rolls: [],
        text: ["You *run*."],
        effects: []
      ),
    ]
    XCTAssertEqual(
      save.story.map(\.text),
      [
        "The Crypt.", "I **run**",
        "You run.",
      ]
    )
  }

  func testSentence() {
    let made = [
      " a bead of wax ": "A bead of wax.",
      "Dust!": "Dust!",
      "“Run.”": "“Run.”",
      " ": "",
    ]
    for (text, sentence) in made {
      XCTAssertEqual(
        text.sentence, sentence
      )
    }
  }

  /// Both lines of a look round, easy or
  /// not.
  func testSigns() {
    for (isOpen, needed) in [
      (true, ""), (false, ", needed 5: "
        + "unnoticed"),
    ] {
      let roll = Roll(
        action: "look",
        label: "Look",
        target: 5,
        result: 9,
        search: Sweep(
          who: "Crypt",
          found: [],
          isOpen: isOpen,
          noticed: ["a thread", "wet wax."]
        )
      )
      let end = "olled 9\(needed). "
        + "A thread. Wet wax."
      XCTAssertEqual(
        roll.summary, "Look: r" + end
      )
      XCTAssertEqual(
        roll.search.map(roll.noted),
        "R" + end
      )
      // With something found as well.
      var lucky = roll
      lucky.search?.found = [
        Stack(item: "key", count: 1),
      ]
      let found = needed.isEmpty
        ? ":" : needed + ","
      let both = "olled 9\(found) found "
        + "key. A thread. Wet wax."
      XCTAssertEqual(
        lucky.summary, "Look: r" + both
      )
      XCTAssertEqual(
        lucky.search.map(lucky.noted),
        "R" + both
      )
    }
  }
}
