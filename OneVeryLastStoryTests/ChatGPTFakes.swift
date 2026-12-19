@testable import OneVeryLastStory
import XCTest

/// A server's answer: its status and body.
struct Reply: Sendable {
  var status = 200
  let lines: [String]

  /// The account's models: one hidden, then
  /// `gpt-test` ("GPT Test").
  static let models = Self(
    lines: [
      """
      {"models": [{"slug": "hidden", \
      "display_name": "Hidden", \
      "visibility": "hide"}, \
      {"slug": "gpt-test", \
      "display_name": "GPT Test", \
      "visibility": "list"}]}
      """,
    ]
  )

  /// A streamed answer: `events`, then
  /// completed.
  static func answer(
    _ events: [String]
  ) -> Self {
    Self(lines: events + [SSE.completed])
  }

  /// An answer calling the narrator's
  /// `correct` with `arguments` (JSON).
  static func correct(
    _ arguments: String
  ) -> Self {
    answer(
      [
        SSE.text("Fixing."),
        SSE.function("correct", arguments),
      ]
    )
  }

  /// The judge keeping `keep`'s changes
  /// ("story" or "check").
  static func rule(_ keep: String) -> Self {
    answer(
      [
        SSE.function(
          "rule",
          #"{"keep": "\#(keep)", "#
            + #""reason": "It misses."}"#
        ),
      ]
    )
  }

  /// A failed answer.
  static func failed(
    _ status: Int,
    code: String? = nil
  ) -> Self {
    let body = code.map {
      #"{"error": {"code": "\#($0)"}}"#
    }
    return Self(
      status: status,
      lines: body.map { [$0] } ?? []
    )
  }
}

/// The replies, in turn, and the requests
/// they answered.
actor Replies {
  private var queue: [Reply]
  private(set) var requests:
    [URLRequest] = []

  init(_ replies: [Reply]) {
    queue = replies
  }

  /// Answers the next request not yet
  /// answered with `reply`.
  func add(_ reply: Reply) {
    queue.append(reply)
  }

  func next(_ request: URLRequest) -> Reply {
    requests.append(request)
    return queue.isEmpty
      ? Reply(status: 500, lines: [])
      : queue.removeFirst()
  }
}

extension URLRequest {
  /// The request's JSON body.
  func json() throws -> [String: Any] {
    let data = try XCTUnwrap(httpBody)
    let json = try JSONSerialization
      .jsonObject(with: data)
    return try XCTUnwrap(
      json as? [String: Any]
    )
  }

  /// The prompt in the request's body.
  func prompt() throws -> String {
    let input = try json()["input"]
    let messages = try XCTUnwrap(
      input as? [[String: String]]
    )
    return try XCTUnwrap(
      messages.first?["content"]
    )
  }
}

/// Answers from `replies`, a line at a time.
struct FakeTransport: Transport {
  let replies: Replies

  init(_ replies: [Reply]) {
    self.replies = Replies(replies)
  }

  func send(
    _ request: URLRequest,
    line: (Int, String) throws -> Void
  ) async throws -> Int {
    let reply = await replies.next(request)
    for text in reply.lines {
      try line(reply.status, text)
    }
    return reply.status
  }
}

/// A signed-in account.
struct FakeAccess: ChatGPTAccess {
  var isSignedIn: Bool {
    true
  }

  func token() -> String {
    "token"
  }
}

/// Streamed events, as `data:` lines.
enum SSE {
  static let completed = line(
    ["type": "response.completed"]
  )

  /// Words of the story.
  static func text(
    _ delta: String
  ) -> String {
    line(
      [
        "type": "response.output_text.delta",
        "delta": delta,
      ]
    )
  }

  /// The tool call for `step`, from the
  /// app's tools' namespace unless given.
  static func call(
    _ step: Step,
    namespace: String = ChatGPT.namespace
  ) -> String {
    let call = Tools.call(for: step)
    return item(
      [
        "type": "function_call",
        "namespace": namespace,
        "name": call.name,
        "arguments": String(
          bytes: call.arguments,
          encoding: .utf8
        ) ?? "",
      ]
    )
  }

  /// A call to `name` with `arguments`
  /// (JSON), from the app's namespace.
  static func function(
    _ name: String,
    _ arguments: String
  ) -> String {
    item(
      [
        "type": "function_call",
        "namespace": ChatGPT.namespace,
        "name": name,
        "arguments": arguments,
      ]
    )
  }

  /// A finished output item.
  static func item(
    _ item: [String: String]
  ) -> String {
    line(
      [
        "type": "response.output_item.done",
        "item": item,
      ]
    )
  }

  /// `event` as a `data:` line.
  static func line(
    _ event: [String: Any]
  ) -> String {
    let data = try? JSONSerialization.data(
      withJSONObject: event
    )
    let json = String(
      bytes: data ?? Data(),
      encoding: .utf8
    )
    return "data: " + (json ?? "")
  }
}

extension TurnKit {
  /// A narrator on ChatGPT, answered by
  /// `transport`.
  func chatGPT(
    _ transport: FakeTransport
  ) -> ModelNarrator {
    ModelNarrator(
      model: ChatGPTModel(
        access: FakeAccess(),
        transport: transport
      )
    )
  }
}
