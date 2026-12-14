@testable import OneVeryLastStory
import XCTest

/// The story as it's told: words written
/// so far, and rolls in their place.
@MainActor
final class TellingTests: XCTestCase {
  private let kit = TurnKit()

  /// Rolls saved before 0.5.0 have no
  /// place, so they come first.
  func testOldRollsComeFirst() throws {
    var save = SeedData.played()
    var pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    pending.told = ["So far."]
    pending.rolls = [
      Roll(
        action: "a",
        label: "Look",
        target: 5,
        result: 6
      ),
    ]
    save.pending = pending
    let look = try save.lastRoll()
    XCTAssertEqual(
      try save.told(after: "Go"),
      [look, "So far."]
    )
  }

  /// The story shows the words told, then
  /// the draft once there is one.
  func testStoryShowsWordsTold() {
    var save = SeedData.played()
    var pending = Pending(
      id: "p", start: 1, message: "Go"
    )
    pending.told = ["So far."]
    save.pending = pending
    XCTAssertEqual(
      save.story.last?.text, "So far."
    )
    let more = save.story(
      writing: "More\n\nAnd more"
    )
    XCTAssertEqual(
      more.suffix(2).map(\.text),
      ["More", "And more"]
    )
    XCTAssertEqual(
      more.map(\.id),
      Array(0..<more.count)
    )
    pending.draft = kit.done
    save.pending = pending
    XCTAssertEqual(
      save.story.last?.text, "Done."
    )
  }

  /// The sample streams its text a word at
  /// a time, rebuilding it exactly.
  func testSampleWords() {
    let text = ["A b c.", "D e."]
    let words = SampleModel.words(text)
    XCTAssertEqual(words.first, "A")
    XCTAssertEqual(words[1], " b")
    XCTAssertEqual(
      words.joined().paragraphs, text
    )
    XCTAssertEqual(
      "  One\n\n\n\nTwo \n\n".paragraphs,
      ["One", "Two"]
    )
  }
}
