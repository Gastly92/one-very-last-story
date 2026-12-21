import Foundation

/// A signed-in ChatGPT account's access
/// token, refreshed as needed.
protocol ChatGPTAccess: Sendable {
  /// Whether a sign-in is kept: `false`
  /// once it's signed out or gone for good.
  var isSignedIn: Bool { get }

  func token() async throws -> String
}

/// No account: what a screen has when none
/// is passed in (`EnvironmentValues`).
struct NoAccess: ChatGPTAccess {
  var isSignedIn: Bool {
    false
  }

  func token() throws -> String {
    throw ChatGPTError.signedOut
  }
}

/// Why a ChatGPT answer failed.
enum ChatGPTError: Error, Equatable {
  /// Sign in again: the token was refused
  /// or access was revoked.
  case signedOut
  /// ChatGPT turned the token down for
  /// this request (401), though the app
  /// still holds one: try again, and sign
  /// in again only if it keeps happening.
  case refused
  /// The plan's usage (or the app's limit
  /// in ChatGPT's settings) ran out.
  case usageLimit
  /// ChatGPT can't serve plan use for now:
  /// try again later.
  case unavailable
  /// The sign-in didn't grant plan use.
  case notAllowed
  /// The account offers no model.
  case noModel
  /// The answer stopped before it was
  /// complete.
  case cutOff
  /// The answer called more than one tool
  /// (each answer is one step).
  case manyCalls
  /// Anything else that came with an
  /// error code: the code, as sent.
  case failed(String)
  /// Anything else without one: the HTTP
  /// status (0 for a failed stream).
  case status(Int)

  init(status: Int, code: String?) {
    let key = code ?? ""
    let mapped = Self.known[key]
      ?? Self(status: status)
    let other: Self = key.isEmpty
      ? .status(status) : .failed(key)
    self = mapped ?? other
  }

  /// The plan-use error codes.
  private static let known: [
    String: Self
  ] = [
    sharing + "usage_limit_exceeded":
      .usageLimit,
    sharing + "usage_unavailable":
      .unavailable,
    sharing + "user_unavailable":
      .unavailable,
    sharing + "user_not_eligible":
      .notAllowed,
    sharing + "invalid_user": .refused,
    scope + "scope_not_authorized":
      .notAllowed,
    scope + "invalid_authorization_"
      + "context": .notAllowed,
  ]
  private static let sharing =
    "subscription_sharing_"
  private static let scope = "chatpass_v2_"

  /// The error an HTTP `status` means by
  /// itself, if any.
  private init?(status: Int) {
    switch status {
    case 401:
      self = .refused
    case 403:
      self = .notAllowed
    case 429:
      self = .usageLimit
    case 503:
      self = .unavailable
    default:
      return nil
    }
  }

  /// The error in a failed answer's JSON
  /// `body`.
  init(status: Int, body: String) {
    let error = try? JSONDecoder().decode(
      Failure.self, from: Data(body.utf8)
    )
    self.init(
      status: status, code: error?.error.code
    )
  }
}

/// A failed answer's body.
private struct Failure: Decodable {
  struct Detail: Decodable {
    let code: String?
  }

  let error: Detail
}

/// The narrator on the user's ChatGPT plan:
/// each answer is one streamed Responses
/// request, with the model picked in
/// Settings (or the first listed one).
struct ChatGPTModel: NarratorModel {
  let access: any ChatGPTAccess
  let transport: any Transport
  /// The picked model's slug, if any.
  let preferred: String?
  private let choice: ModelChoice

  init(
    access: any ChatGPTAccess,
    transport: any Transport,
    preferred: String? = nil
  ) {
    self.access = access
    self.transport = transport
    self.preferred = preferred
    choice = ModelChoice()
  }

  func respond(
    _ context: TurnContext
  ) -> AsyncThrowingStream<
    ModelEvent, any Error
  > {
    AsyncThrowingStream { answer in
      let task = Task {
        do {
          try await stream(context) {
            answer.yield($0)
          }
          answer.finish()
        } catch {
          answer.finish(throwing: error)
        }
      }
      answer.onTermination = { _ in
        task.cancel()
      }
    }
  }

  /// Streams the answer for `context`,
  /// passing each event to `yield`.
  private func stream(
    _ context: TurnContext,
    _ yield: (ModelEvent) -> Void
  ) async throws {
    let token = try await access.token()
    let model = try await slug(token)
    let call = try await ChatGPT.send(
      try ChatGPT.answer(
        context, model: model, token: token
      ),
      over: transport
    ) {
      yield(.text($0))
    }
    // The step only once the answer has
    // succeeded, so a failed one saves
    // nothing.
    if let call {
      yield(.call(call))
    }
  }

  /// The model to ask: the picked one, or
  /// the first the plan lists, kept once
  /// looked up.
  func slug(
    _ token: String
  ) async throws -> String {
    try await choice.slug {
      try await ChatGPT.models(
        token: token, transport: transport
      )
      .pick(preferred)
    }
  }

  static func isOK(
    _ status: Int
  ) -> Bool {
    (200..<300).contains(status)
  }
}

extension ChatGPT {
  /// Sends `request` over `transport` and
  /// reads its streamed answer, passing its
  /// words to `yield` as they come. Returns
  /// its one tool call, if any, once the
  /// answer has completed.
  static func send(
    _ request: URLRequest,
    over transport: any Transport,
    yield: (String) -> Void
  ) async throws -> ToolCall? {
    try await read(
      request, over: transport, yield: yield
    ).call
  }

  /// As `send`, returning all that was
  /// read: the call, and a picture if the
  /// answer painted one.
  static func read(
    _ request: URLRequest,
    over transport: any Transport,
    yield: (String) -> Void
  ) async throws -> EventReader {
    var reader = EventReader()
    let status = try await transport.send(
      request
    ) { status, line in
      guard ChatGPTModel.isOK(status) else {
        reader.body += line
        return
      }
      if let words = try reader.read(line) {
        yield(words)
      }
    }
    guard ChatGPTModel.isOK(status) else {
      throw ChatGPTError(
        status: status, body: reader.body
      )
    }
    guard reader.isDone else {
      throw ChatGPTError.cutOff
    }
    return reader
  }
}

/// The model picked for the account, kept
/// once picked.
actor ModelChoice {
  private var picked: String?

  /// The picked model, or `pick`'s.
  func slug(
    _ pick: @Sendable () async throws
      -> String
  ) async throws -> String {
    if let picked {
      return picked
    }
    let slug = try await pick()
    picked = slug
    return slug
  }
}

/// Reads a streamed answer's events, one
/// `data:` line each: its words as they
/// come, and its one tool call, held until
/// the answer completes.
struct EventReader {
  /// Whether the answer completed.
  private(set) var isDone = false
  /// The answer's tool call, if any.
  private(set) var call: ToolCall?
  /// The picture the answer painted, if
  /// any, as base64.
  private(set) var picture: String?
  /// A failed answer's body, as read.
  var body = ""

  /// The words in `line`, if any (other
  /// lines, like `event:` or `[DONE]`, are
  /// skipped).
  mutating func read(
    _ line: String
  ) throws -> String? {
    let event = try? JSONDecoder().decode(
      StreamEvent.self,
      from: Data(line.dropFirst(5).utf8)
    )
    guard line.hasPrefix("data:"),
      let event
    else { return nil }
    switch event.type {
    case "response.output_text.delta":
      return event.delta ?? ""
    case "response.output_item.done":
      try hold(event.item?.call)
      picture = event.item?.picture
        ?? picture
      return nil
    case "response.completed":
      isDone = true
      return nil
    case "response.failed":
      throw ChatGPTError(
        status: 0,
        code: event.response?.error?.code
      )
    case "response.incomplete":
      throw ChatGPTError.cutOff
    case "error":
      throw ChatGPTError(
        status: 0, code: event.code
      )
    default:
      return nil
    }
  }

  /// Holds `found`, the answer's call; a
  /// second one fails the answer.
  private mutating func hold(
    _ found: ToolCall?
  ) throws {
    guard let found else {
      return
    }
    guard call == nil else {
      throw ChatGPTError.manyCalls
    }
    call = found
  }
}

/// One event of a streamed answer (the
/// fields the narrator reads).
private struct StreamEvent: Decodable {
  struct Item: Decodable {
    let type: String
    let name: String?
    let namespace: String?
    let arguments: String?
    let result: String?

    /// The picture this item is, if it's
    /// the image tool's.
    var picture: String? {
      type == "image_generation_call"
        ? result : nil
    }

    /// The tool call this item is, if any.
    /// A call from another namespace keeps
    /// it in its name, so it's unknown.
    var call: ToolCall? {
      guard type == "function_call",
        let name
      else { return nil }
      var full = name
      if let namespace,
        namespace != ChatGPT.namespace {
        full = namespace + "." + name
      }
      return ToolCall(
        name: full,
        arguments: Data(
          (arguments ?? "").utf8
        )
      )
    }
  }

  struct Answer: Decodable {
    let error: Failure.Detail?
  }

  let type: String
  let delta: String?
  let item: Item?
  let response: Answer?
  let code: String?
}
