@testable import OneVeryLastStory
import XCTest

/// The load and items' details in a new
/// adventure and in the prompts.
@MainActor
final class LoadPromptTests: XCTestCase {
  /// `begin` sets what the character can
  /// carry and each item's details,
  /// trimmed and bounded.
  func testOpening() throws {
    let json = """
      {"title": "Ash", "intro": ["Go."],
      "layers": [{"name": "grit",
      "size": 10}], "carry": 30,
      "suggestions": ["Wait"],
      "items": [{"item": "rope",
      "count": 2, "weight": 4,
      "note": " Hemp. "},
      {"item": "bag", "count": 1,
      "weight": -1, "holds": 10}]}
      """
    let opening = try ChatGPTWriter.opening(
      ToolCall(
        name: "begin",
        arguments: Data(json.utf8)
      )
    )
    let begun = opening.save
    XCTAssertEqual(begun.limit, 30)
    XCTAssertEqual(begun.load, 8)
    XCTAssertEqual(begun.room, 40)
    XCTAssertEqual(
      begun.items[0].note, "Hemp."
    )
    XCTAssertNil(begun.items[1].weight)
    var heavy = opening
    heavy.carry = -5
    XCTAssertEqual(heavy.save.limit, 0)
  }

  /// The prompts list the load against
  /// the limit and what's known of each
  /// item, the newest that fit.
  func testPrompt() throws {
    var save = Save.start()
    XCTAssertEqual(
      ChatGPT.load(save),
      "Load: 0, no limit\nItem details: "
    )
    save = try save.applying(
      [
        .limit(3),
        .add(item: "bag", count: 1),
        .add(item: "rope", count: 1),
        .detail(
          item: "bag", Detail(holds: 1.5)
        ),
        .detail(
          item: "rope",
          Detail(note: "Hemp.", weight: 4)
        ),
      ]
    )
    XCTAssertEqual(
      ChatGPT.load(save),
      """
      Load: 4 of 4.5, fine
      Item details: bag: holds 1.5; \
      rope: weighs 4, Hemp.
      """
    )
    save.limit = 1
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
    XCTAssertTrue(
      prompt.contains(
        "Load: 4 of 2.5, encumbered"
      )
    )
  }

  /// Only the newest items' details that
  /// fit are sent.
  func testBudget() {
    var save = Save.start()
    let note = String(
      repeating: "n",
      count: Detail.noteLength
    )
    save.items = (0..<40).map {
      Stack(item: "thing \($0)", count: 1)
        .noting(Detail(note: note))
    }
    let listed = ChatGPT.load(save)
    XCTAssertLessThan(
      listed.count, ChatGPT.detailShare + 60
    )
    XCTAssertTrue(
      listed.contains("thing 39:")
    )
    XCTAssertFalse(
      listed.contains("thing 0:")
    )
  }
}
