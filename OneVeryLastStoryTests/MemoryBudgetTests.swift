@testable import OneVeryLastStory
import XCTest

/// How much of a story's past a request
/// carries: turns from before summaries
/// keep the window they had, and a long
/// story's summaries and journal stay
/// within their budget.
@MainActor
final class MemoryBudgetTests: XCTestCase {
  /// A turn from before 0.5.11 (no
  /// summary), told in `count` paragraphs.
  private func legacy(
    _ number: Int,
    paragraphs count: Int = 1
  ) -> Entry {
    Entry(
      id: "\(number)",
      message: "Do \(number)",
      rolls: [],
      text: (0..<count).map {
        "Told \(number).\($0)."
      },
      effects: []
    )
  }

  /// `text` padded to `length` characters.
  private func padded(
    _ text: String,
    to length: Int
  ) -> String {
    text.padding(
      toLength: length,
      withPad: "x",
      startingAt: 0
    )
  }

  /// Seven short turns from an older build
  /// fit the 24 lines sent then, so the
  /// first still goes in full; longer ones
  /// keep only the last six.
  func testUpgrade() {
    var save = Save.start()
    save.log = (0..<7).map { legacy($0) }
    XCTAssertEqual(ChatGPT.full(save), 7)
    let story = ChatGPT.story(save)
    XCTAssertTrue(
      story.contains("Told 0.0.")
    )
    XCTAssertEqual(
      story.components(
        separatedBy: "Told 6.0."
      )
      .count,
      2
    )
    save.log = (0..<7).map {
      legacy($0, paragraphs: 4)
    }
    XCTAssertEqual(ChatGPT.full(save), 6)
    XCTAssertFalse(
      ChatGPT.story(save).contains("Told 0.")
    )
  }

  /// A summed-up turn before the last six
  /// goes by its summary, even when older
  /// turns without one would fit.
  func testMixed() {
    var save = Save.start()
    save.log = (0..<8).map { legacy($0) }
    save.log[1].gist = "Sum 1."
    XCTAssertEqual(ChatGPT.full(save), 6)
    let story = ChatGPT.story(save)
    XCTAssertTrue(story.contains("- Sum 1."))
    XCTAssertFalse(story.contains("Told 1."))
    XCTAssertFalse(story.contains("Told 0."))
  }

  /// The newest lines that fit are kept,
  /// in order.
  func testFitting() {
    XCTAssertEqual(
      ChatGPT.fitting(
        ["aaaa", "bb", "c"], in: 7
      ),
      ["bb", "c"]
    )
    XCTAssertEqual(
      ChatGPT.fitting(["a"], in: 2), []
    )
  }

  /// A long story with the longest
  /// summaries and a full journal: the
  /// whole prompt stays within the memory
  /// budget plus the opening and the last
  /// turns, keeps the newest of each, and
  /// drops the oldest.
  func testLongSave() {
    var save = Save.start()
    save.log = (0..<500).map {
      var turn = legacy($0)
      turn.gist = padded(
        "Sum \($0).", to: Entry.gistLength
      )
      return turn
    }
    save.journal = (0..<Figure.most).map {
      Figure(
        name: padded(
          "Name \($0).",
          to: Figure.nameLength
        ),
        kind: .thing,
        note: padded(
          "Note.", to: Figure.noteLength
        )
      )
    }
    let prompt = ChatGPT.prompt(
      TurnContext(
        save: save,
        pending: Pending(
          id: "t", start: 0, message: "Wait"
        ),
        staged: save,
        telling: Telling()
      )
    )
    XCTAssertLessThan(
      prompt.count, ChatGPT.memory + 1000
    )
    XCTAssertLessThanOrEqual(
      ChatGPT.journal(save.journal).count,
      ChatGPT.journalShare
    )
    for kept in [
      "Told 499.", "Sum 493.", "Name 199.",
    ] {
      XCTAssertTrue(prompt.contains(kept))
    }
    for gone in ["Sum 0.", "Name 0."] {
      XCTAssertFalse(prompt.contains(gone))
    }
  }
}
