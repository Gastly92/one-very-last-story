import Foundation

/// A signed-in ChatGPT account's access
/// token, refreshed as needed.
protocol ChatGPTAccess: Sendable {
  func token() async throws -> String
}

/// No account yet: sign-in comes in a later
/// PR (roadmap PR 5b).
struct NoAccess: ChatGPTAccess {
  func token() throws -> String {
    throw ChatGPTError.signedOut
  }
}

/// Why a ChatGPT answer failed.
enum ChatGPTError: Error, Equatable {
  /// Sign in again: the token was refused
  /// or access was revoked.
  case signedOut
  /// The plan's usage (or the app's limit
  /// in ChatGPT's settings) ran out.
  case usageLimit
  /// The sign-in didn't grant plan use.
  case notAllowed
  /// The account offers no model.
  case noModel
  /// The answer stopped before it was
  /// complete.
  case cutOff
  /// Anything else, by its error code (or
  /// HTTP status).
  case failed(String)

  init(status: Int, code: String?) {
    let key = code ?? ""
    let mapped = Self.known[key]
      ?? Self(status: status)
    self = mapped ?? .failed(
      key.isEmpty ? "\(status)" : key
    )
  }

  /// The plan-use error codes.
  private static let known: [
    String: Self
  ] = [
    sharing + "usage_limit_exceeded":
      .usageLimit,
    sharing + "usage_unavailable":
      .usageLimit,
    sharing + "invalid_user": .signedOut,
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
      self = .signedOut
    case 403:
      self = .notAllowed
    case 429:
      self = .usageLimit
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
/// request, with the first listed model.
struct ChatGPTModel: NarratorModel {
  let access: any ChatGPTAccess
  let transport: any Transport
  private let choice: ModelChoice

  init(
    access: any ChatGPTAccess,
    transport: any Transport
  ) {
    self.access = access
    self.transport = transport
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
    let model = try await choice.slug {
      try await pick(token)
    }
    var reader = EventReader()
    let status = try await transport.send(
      try ChatGPT.answer(
        context, model: model, token: token
      )
    ) { status, line in
      guard Self.isOK(status) else {
        reader.body += line
        return
      }
      if let event = try reader.read(line) {
        yield(event)
      }
    }
    guard Self.isOK(status) else {
      throw ChatGPTError(
        status: status, body: reader.body
      )
    }
    guard reader.isDone else {
      throw ChatGPTError.cutOff
    }
  }

  /// The first model the account lists.
  private func pick(
    _ token: String
  ) async throws -> String {
    var body = ""
    let status = try await transport.send(
      try ChatGPT.request(
        "models", token: token
      )
    ) { _, line in
      body += line + "\n"
    }
    guard Self.isOK(status) else {
      throw ChatGPTError(
        status: status, body: body
      )
    }
    let list = try JSONDecoder().decode(
      ModelList.self, from: Data(body.utf8)
    )
    let listed = list.models.first {
      $0.visibility == "list"
    }
    guard let listed else {
      throw ChatGPTError.noModel
    }
    return listed.slug
  }

  private static func isOK(
    _ status: Int
  ) -> Bool {
    (200..<300).contains(status)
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

/// The account's models.
private struct ModelList: Decodable {
  struct Model: Decodable {
    let slug: String
    let visibility: String
  }

  let models: [Model]
}

/// Reads a streamed answer's events, one
/// `data:` line each, into the narrator's.
struct EventReader {
  /// Whether the answer completed.
  private(set) var isDone = false
  /// A failed answer's body, as read.
  var body = ""

  /// The narrator's event in `line`, if any
  /// (other lines, like `event:` or
  /// `[DONE]`, are skipped).
  mutating func read(
    _ line: String
  ) throws -> ModelEvent? {
    let event = try? JSONDecoder().decode(
      StreamEvent.self,
      from: Data(line.dropFirst(5).utf8)
    )
    guard line.hasPrefix("data:"),
      let event
    else { return nil }
    switch event.type {
    case "response.output_text.delta":
      return .text(event.delta ?? "")
    case "response.output_item.done":
      return event.item?.call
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
}

/// One event of a streamed answer (the
/// fields the narrator reads).
private struct StreamEvent: Decodable {
  struct Item: Decodable {
    let type: String
    let name: String?
    let arguments: String?

    /// The tool call this item is, if any.
    var call: ModelEvent? {
      guard type == "function_call",
        let name
      else { return nil }
      return .call(
        ToolCall(
          name: name,
          arguments: Data(
            (arguments ?? "").utf8
          )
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
