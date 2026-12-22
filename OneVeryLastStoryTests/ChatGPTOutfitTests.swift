@testable import OneVeryLastStory
import XCTest

/// The check on a new adventure's kit, with
/// fake answers: what it's sent, what it
/// adds, and what a failed check leaves.
final class ChatGPTOutfitTests: XCTestCase {
  private let opening = Opening(
    title: "The Tide Bargain",
    intro: ["The sea speaks."],
    layers: [
      Opening.Reserve(
        name: "grit", size: 12
      ),
    ],
    items: [
      Stack(item: "gold", count: 3),
      Stack(
        item: "lamp",
        count: 1,
        place: "in hand"
      ),
    ],
    suggestions: ["Answer it"]
  )

  /// A playable opening, as `begin`'s
  /// arguments.
  private let begin = """
    {"title": "The Tide Bargain", \
    "intro": ["The sea speaks."], \
    "layers": [{"name": "grit", \
    "size": 12}], \
    "items": [{"item": "gold", \
    "count": 3}], \
    "suggestions": ["Answer it"]}
    """

  private func complete(
    _ missing: String
  ) -> Reply {
    .answer(
      [
        SSE.function(
          "complete",
          #"{"missing": \#(missing)}"#
        ),
      ]
    )
  }

  private func writer(
    _ replies: [Reply]
  ) -> (ChatGPTWriter, FakeTransport) {
    let transport = FakeTransport(
      [
        .models,
        .answer(
          [SSE.function("begin", begin)]
        ),
      ] + replies
    )
    let writer = ChatGPTWriter(
      access: FakeAccess(),
      transport: transport,
      preferred: "gpt-test"
    )
    return (writer, transport)
  }

  /// The check sees the title, the opening
  /// and the kit with its places,
  /// unstored, with only `complete`; what
  /// it finds missing joins the kit.
  func testWhatTheCheckIsAsked()
    async throws {
    let boots = """
      [{"item": "boots", "count": 1, \
      "place": "worn"}]
      """
    let (writer, transport) = writer(
      [complete(boots)]
    )
    let opened = try await writer.open("Sea")
    XCTAssertEqual(
      opened.items.map(\.item),
      ["gold", "boots"]
    )
    XCTAssertEqual(
      opened.items.last?.place, "worn"
    )
    let sent = await transport.replies
      .requests
    let request = try XCTUnwrap(sent.last)
    let body = try request.json()
    XCTAssertEqual(
      body["instructions"] as? String,
      ChatGPT.outfitRules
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
      ["complete"]
    )
    let prompt = try request.prompt()
    for shown in [
      "The Tide Bargain",
      "The sea speaks.",
      "gold ×3",
    ] {
      XCTAssertTrue(
        prompt.contains(shown), shown
      )
    }
  }

  /// The kit as the check sees it shows
  /// where things are.
  func testKit() {
    XCTAssertTrue(
      ChatGPT.kit(opening)
        .contains("lamp ×1 (in hand)")
    )
  }

  /// A check that fails, answers with no
  /// call, or calls something else leaves
  /// the kit as written.
  func testFailedChecks() async throws {
    let none = Reply.answer(
      [SSE.text("Looks fine.")]
    )
    let other = Reply.answer(
      [SSE.function("begin", begin)]
    )
    let bad = complete(#"{"item": 1}"#)
    let replies: [[Reply]] = [
      [], [none], [other], [bad],
      [.failed(429)],
    ]
    for reply in replies {
      let (writer, _) = writer(reply)
      let opened = try await writer
        .open("Sea")
      XCTAssertEqual(
        opened.items.map(\.item), ["gold"]
      )
    }
  }

  /// A check that stalls is given up on:
  /// the adventure opens with the kit as
  /// written, within the writer's
  /// patience.
  func testStalledCheck() async throws {
    let (_, transport) = writer([])
    let writer = ChatGPTWriter(
      access: FakeAccess(),
      transport: Stalls(transport),
      preferred: "gpt-test",
      patience: .milliseconds(50)
    )
    let clock = ContinuousClock()
    let start = clock.now
    let opened = try await writer
      .open("Sea")
    XCTAssertEqual(
      opened.items.map(\.item), ["gold"]
    )
    XCTAssertLessThan(
      clock.now - start, .seconds(30)
    )
  }

  /// Only new, named items with a count
  /// that can be kept are added; what the
  /// kit has, in any case, stays as it is.
  func testAdding() {
    let added = opening.adding(
      [
        Stack(item: "Gold", count: 9),
        Stack(item: " lamp ", count: 1),
        Stack(item: "boots", count: 1),
        Stack(item: "boots", count: 2),
        Stack(item: "socks", count: 0),
        Stack(
          item: "sand",
          count: Stack.most + 1
        ),
        Stack(item: "  ", count: 1),
      ]
    )
    XCTAssertEqual(
      added.items,
      opening.items
        + [Stack(item: "boots", count: 1)]
    )
    XCTAssertEqual(
      added.title, opening.title
    )
    XCTAssertEqual(
      added.intro, opening.intro
    )
    XCTAssertEqual(
      added.layers, opening.layers
    )
    XCTAssertEqual(
      added.suggestions, opening.suggestions
    )
  }
}

/// Answers like `inner`, except the kit
/// check, which never answers until it's
/// cancelled.
private struct Stalls: Transport {
  let inner: FakeTransport

  init(_ inner: FakeTransport) {
    self.inner = inner
  }

  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    let body = request.httpBody ?? Data()
    let text = String(
      bytes: body, encoding: .utf8
    ) ?? ""
    if text.contains("\"complete\"") {
      try await Task.sleep(
        for: .seconds(600)
      )
    }
    return try await inner.send(
      request, line: line
    )
  }
}
