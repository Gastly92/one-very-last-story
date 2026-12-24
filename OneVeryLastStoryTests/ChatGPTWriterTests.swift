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
    "layers": [{"name": "grit", \
    "size": 12}], \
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
      // An empty layer.
      begin.replacingOccurrences(
        of: "\"size\": 12",
        with: "\"size\": 0"
      ),
      // A layer with no name.
      begin.replacingOccurrences(
        of: "\"grit\"", with: "\" \""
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
  /// It says each step as it gets there,
  /// and asks for the style it was given.
  func testSaysEachStep() async throws {
    let transport = FakeTransport(
      [
        .models,
        .answer(
          [SSE.function("begin", begin)]
        ),
      ]
    )
    let seen = Seen()
    _ = try await ChatGPTWriter(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test",
      style: Style(tone: .dark)
    ) { seen.steps.append($0) }
    .open("Bees")
    let steps = await seen.steps
    XCTAssertEqual(
      steps, [.writing, .checking]
    )
    let sent = await transport.replies
      .requests
    let asked = try sent[1].prompt()
    XCTAssertTrue(
      asked.contains("tone dark (grim")
    )
  }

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
    XCTAssertEqual(
      opening.layers.map(\.size), [12]
    )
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
  /// surprise the player, from what the
  /// app drew.
  func testSurprise() throws {
    let spark = Spark { _ in 0 }
    let request = try ChatGPT.writing(
      "",
      model: "gpt-test",
      token: "token",
      spark: spark
    )
    let asked = ChatGPT.surprise(spark)
    let told = ChatGPT.manner(nil)
    XCTAssertEqual(
      try request.prompt(),
      "\(asked)\n\n\(told)"
    )
    for drawn in [
      "a heist",
      "in a desert caravan town",
      "a disgraced cook",
      "a wedding that must not happen",
    ] {
      XCTAssertTrue(asked.contains(drawn))
    }
    // A typed idea gets no draw.
    let typed = try ChatGPT.writing(
      "Bees",
      model: "gpt-test",
      token: "token"
    )
    XCTAssertFalse(
      try typed.prompt().contains("drew")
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

/// The steps a writer said it reached.
@MainActor
private final class Seen {
  var steps: [WritingStep] = []
}
