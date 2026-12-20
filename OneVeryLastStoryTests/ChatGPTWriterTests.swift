@testable import OneVeryLastStory
import XCTest

/// ChatGPT's writer, with fake answers:
/// what it's sent and which openings it
/// takes.
final class ChatGPTWriterTests: XCTestCase {
  /// A playable opening, as `begin`'s
  /// arguments.
  private let begin = """
    {"title": "The Tide Bargain", \
    "intro": ["The sea speaks."], \
    "health": 12, \
    "items": [{"item": "gold", \
    "count": 3}, {"item": "lamp", \
    "count": 1, "place": "in hand"}], \
    "suggestions": ["Answer it"]}
    """

  private func call(
    _ arguments: String,
    name: String = "begin"
  ) -> ToolCall {
    ToolCall(
      name: name,
      arguments: Data(arguments.utf8)
    )
  }

  /// Openings the game can't start from.
  private var broken: [String] {
    [
      // Not an opening at all.
      #"{"title": "Bees"}"#,
      // No title.
      begin.replacingOccurrences(
        of: "The Tide Bargain", with: " "
      ),
      // No health.
      begin.replacingOccurrences(
        of: "\"health\": 12",
        with: "\"health\": 0"
      ),
      // More of an item than is kept.
      begin.replacingOccurrences(
        of: "\"count\": 3",
        with: "\"count\": 1000000"
      ),
      // None of an item.
      begin.replacingOccurrences(
        of: "\"count\": 3",
        with: "\"count\": 0"
      ),
      // An item listed twice.
      begin.replacingOccurrences(
        of: "\"lamp\"", with: "\"gold\""
      ),
      // Nothing to do first.
      begin.replacingOccurrences(
        of: "[\"Answer it\"]", with: "[]"
      ),
      // A blank suggestion.
      begin.replacingOccurrences(
        of: "[\"Answer it\"]",
        with: "[\"   \"]"
      ),
      // The same suggestion twice, and
      // again once trimmed.
      begin.replacingOccurrences(
        of: "\"Answer it\"]",
        with: "\"Look\", \"Look\"]"
      ),
      begin.replacingOccurrences(
        of: "\"Answer it\"]",
        with: "\"Look\", \" Look\"]"
      ),
      // A blank paragraph.
      begin.replacingOccurrences(
        of: "The sea speaks.", with: ""
      ),
    ]
  }

  /// The writer gets the idea, unstored,
  /// with only `begin`, on the picked
  /// model, and opens what it calls.
  func testWhatTheWriterIsAsked()
    async throws {
    let transport = FakeTransport(
      [
        .models,
        .answer(
          [SSE.function("begin", begin)]
        ),
      ]
    )
    let opening = try await ChatGPTWriter(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test"
    )
    .open("A lighthouse keeper")
    XCTAssertEqual(opening.health, 12)
    XCTAssertEqual(
      opening.items.last?.place, "in hand"
    )
    let sent = await transport.replies
      .requests
    // Models, the opening, the kit check.
    XCTAssertEqual(sent.count, 3)
    let request = sent[1]
    let body = try request.json()
    XCTAssertEqual(
      body["model"] as? String, "gpt-test"
    )
    XCTAssertEqual(
      body["instructions"] as? String,
      ChatGPT.opening
    )
    XCTAssertEqual(
      body["store"] as? Bool, false
    )
    let spaces = body["tools"]
      as? [[String: Any]]
    let tools = spaces?.first?["tools"]
      as? [[String: Any]]
    XCTAssertEqual(
      tools?.compactMap { $0["name"] }
        as? [String],
      ["begin"]
    )
    XCTAssertTrue(
      try request.prompt()
        .contains("A lighthouse keeper")
    )
  }

  /// With no idea, the writer is asked to
  /// surprise the player.
  func testSurprise() throws {
    let request = try ChatGPT.writing(
      "", model: "gpt-test", token: "token"
    )
    XCTAssertEqual(
      try request.prompt(), ChatGPT.surprise
    )
  }

  /// An answer with no opening gives none.
  func testNoOpening() async {
    let transport = FakeTransport(
      [.models, .answer([SSE.text("Hm.")])]
    )
    do {
      _ = try await ChatGPTWriter(
        access: FakeAccess(),
        transport: transport,
        preferred: nil
      )
      .open("Bees")
      XCTFail("Opened")
    } catch {
      XCTAssertEqual(
        error as? ReviewError, .noCall
      )
    }
  }

  /// Another tool, or an opening the game
  /// can't start from, isn't taken.
  func testUnplayableOpenings() throws {
    XCTAssertNoThrow(
      try ChatGPTWriter.opening(call(begin))
    )
    XCTAssertThrowsError(
      try ChatGPTWriter.opening(
        call(begin, name: "finish")
      )
    ) {
      XCTAssertEqual(
        $0 as? ToolError,
        .unknown("finish")
      )
    }
    for json in broken {
      XCTAssertThrowsError(
        try ChatGPTWriter.opening(
          call(json)
        ),
        json
      ) {
        XCTAssertEqual(
          $0 as? ToolError,
          .invalid("begin")
        )
      }
    }
  }
}
