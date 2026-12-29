import Foundation

/// The reviewer on the user's ChatGPT plan:
/// one streamed Responses request reads a
/// finished turn's text for what it changed,
/// with the model picked in Settings (or the
/// first listed one). Like every reviewer,
/// it never sees the narrator's proposed
/// changes or roll costs. Its one tool call
/// reports the changes (`report`) or asks
/// the player a question (`ask`). It also
/// judges a turn the narrator's correction
/// didn't settle (`judge`). A review
/// that can't be used (no call, two, or
/// one that doesn't fit) fails as `Refused`,
/// quoting what was sent.
struct ChatGPTReviewer: Reviewer {
  /// The reviewer's tools' names.
  enum Name: String {
    case report, ask
  }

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

  func review(
    _ request: ReviewRequest
  ) async throws -> Review {
    let token = try await access.token()
    let call: ToolCall?
    do {
      call = try await ChatGPT.send(
        try ChatGPT.review(
          request,
          model: try await model(token),
          token: token
        ),
        over: transport
      ) { _ in
        // Its words aren't the review.
      }
    } catch ChatGPTError.manyCalls {
      throw Refused.crowded
    }
    guard let call else {
      throw Refused.silent
    }
    do {
      return try Self.review(call)
    } catch let error as ToolError {
      throw Refused(error, call: call)
    }
  }

  func judge(
    _ dispute: Dispute
  ) async throws -> Ruling {
    let token = try await access.token()
    let call = try await ChatGPT.send(
      try ChatGPT.judging(
        dispute,
        model: try await model(token),
        token: token
      ),
      over: transport
    ) { _ in
      // Only its call is the ruling.
    }
    guard let call else {
      throw ReviewError.noCall
    }
    return try Self.ruling(call)
  }

  /// The picked model's slug, or the first
  /// listed one's.
  private func model(
    _ token: String
  ) async throws -> String {
    try await choice.slug {
      try await ChatGPT.models(
        token: token, transport: transport
      )
      .pick(preferred)
    }
  }

  /// The review `call` gives, or
  /// `ToolError` if it isn't one of the
  /// reviewer's tools or doesn't fit it.
  static func review(
    _ call: ToolCall
  ) throws -> Review {
    guard let name = Name(
      rawValue: call.name
    ) else {
      throw ToolError.unknown(call.name)
    }
    let json = call.arguments
    let decoder = JSONDecoder()
    do {
      switch name {
      case .report:
        let report = try decoder.decode(
          Report.self, from: json
        )
        return .changes(
          try report.effects.map {
            try $0.effect()
          },
          evidence: report.evidence
        )
      case .ask:
        let ask = try decoder.decode(
          Ask.self, from: json
        )
        return .unclear(ask.question)
      }
    } catch is DecodingError {
      throw ToolError.invalid(call.name)
    }
  }
}

/// Why a review gave no answer.
enum ReviewError: Error, Equatable {
  /// The answer called none of its tools
  /// (the reviewer's, the narrator's
  /// `correct`, or the writer's `begin`).
  case noCall
}

/// `report`'s arguments.
private struct Report: Decodable {
  let effects: [ToolEffect]
  let evidence: String
}

private extension [String: Any] {
  /// Whether this tool is `report`.
  var isReport: Bool {
    self["name"] as? String
      == ChatGPTReviewer.Name.report.rawValue
  }
}

/// `ask`'s arguments.
private struct Ask: Decodable {
  let question: String
}

extension ChatGPT {
  /// The request for the reviewer's
  /// reading of `turn`.
  static func review(
    _ turn: ReviewRequest,
    model: String,
    token: String
  ) throws -> URLRequest {
    let all = try JSONSerialization
      .jsonObject(
        with: Data(reviewTools.utf8)
      ) as? [[String: Any]] ?? []
    // Out of questions: it can only report.
    let functions = turn.canAsk ? all
      : all.filter(\.isReport)
    let review: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the turn's review.",
      "tools": functions,
    ]
    let message = [
      "role": "user",
      "content": reading(turn),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": reviewing,
      "input": [message],
      "tools": [review],
      "store": false,
      "stream": true,
    ]
    return try request(
      "responses",
      token: token,
      body: try JSONSerialization.data(
        withJSONObject: body
      )
    )
  }

  /// What the reviewer is told, every
  /// request.
  static let reviewing = """
    You check one turn of a solo tabletop \
    adventure, after it's told and before \
    it's saved. Read the turn as told and \
    find every change it shows to the \
    character: items gained, used or lost \
    (money is items, named as the \
    character's items name it, whatever a \
    seller took), harm taken \
    or mended. The character has no \
    health number, only the layers \
    listed (what keeps them in the \
    fight): report harm as `hurt` and \
    mending as `heal`, by how much, \
    whichever layer it lands on; a layer \
    gained or lost isn't yours to report. \
    Include what an action took \
    whatever its roll, like an arrow or a \
    bullet that missed, and what the \
    character takes up to use, like a \
    bell from a chest or a wrench from a \
    bench. Name items as the character's \
    items do; a new item gets a short name \
    of its own. Don't report where things \
    are (no `move`). Companions carry \
    their own things, listed apart: \
    report what the character hands them \
    or gets from them as the character's \
    own loss or gain, and nothing else \
    about theirs (no `who`, `join` or \
    `leave`). Pools and skills aren't \
    yours to report either (no `spend`, \
    `restore`, `grow`, `learn`, `forget` \
    or `rate`), nor are items' details or \
    the carrying limit (no `describe` or \
    `limit`). A roll that starts with \
    someone's name is theirs, not the \
    character's. Don't judge the \
    story or the rules, and don't count \
    what the text only plans or imagines.

    Call `report` with the changes (none \
    if nothing changed) and the words that \
    show them. Only if the text leaves \
    unclear a fact no roll settled, such as \
    which of two items was used, call `ask` \
    instead, with one short question for \
    the player in their language. Once the \
    player's answers settle it, report. \
    Call exactly one tool, once.
    """

  /// The turn as the reviewer sees it: the
  /// character before it, what the player
  /// did, the rolls, the text and the
  /// player's answers.
  static func reading(
    _ turn: ReviewRequest
  ) -> String {
    let rolls = turn.rolls.map(\.summary)
    return """
      The character before the turn: \
      layers \(layers(turn.layers)), \
      items: \
      \(items(turn.items)).
      Companions' own things: \
      \(party(turn.party))

      The player: \(turn.message)

      Rolls: \(rolls.joined(separator: "; "))

      The turn as told:
      \(turn.text.joined(separator: "\n\n"))

      The player's answers to your \
      questions: \
      \(turn.answers.joined(separator: "; "))
      \(turn.canAsk ? "" : outOfQuestions)
      """
  }

  /// Told to the reviewer once it has
  /// asked all it may.
  static let outOfQuestions = """

    You've asked all you may: report now.
    """

  /// The reviewer's tools, as the Responses
  /// API takes them.
  static let reviewTools = """
    [{"type": "function", "name": "report",
    "description": "report every change \
    the turn's text shows to the \
    character, none if nothing changed.",
    "parameters": {"type": "object",
    "properties": {
    "effects": {"type": "array",
    "items": \(change)},
    "evidence": {"type": "string",
    "description": "the words that show \
    the changes."}},
    "required": ["effects", "evidence"]}},
    {"type": "function", "name": "ask",
    "description": "ask the player one \
    short question about a fact the text \
    leaves unclear and no roll settled.",
    "parameters": {"type": "object",
    "properties": {
    "question": {"type": "string"}},
    "required": ["question"]}}]
    """
}
