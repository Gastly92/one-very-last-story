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
/// didn't settle (`judge`), gives the
/// character's defense (`guarding`) and
/// rules on their life (`sentence`), each
/// a request of its own. A review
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
  let choice: ModelChoice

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
    let call = try await consult(
      "the review"
    ) { model, token in
      try ChatGPT.review(
        request, model: model, token: token
      )
    }
    return try Self.answer(
      call, with: Self.review
    )
  }

  /// The one call that answers `request`,
  /// made with the model and a token;
  /// fails as `Refused`, naming `who`, if
  /// there was none, or more than one.
  func consult(
    _ who: String,
    _ request: (String, String) throws
      -> URLRequest
  ) async throws -> ToolCall {
    let token = try await access.token()
    let call: ToolCall?
    do {
      call = try await ChatGPT.send(
        try request(
          try await model(token), token
        ),
        over: transport
      ) { _ in
        // Its words aren't the answer.
      }
    } catch ChatGPTError.manyCalls {
      throw Refused.crowded(who)
    }
    guard let call else {
      throw Refused.silent(who)
    }
    return call
  }

  /// What `read` makes of `call`; fails as
  /// `Refused`, quoting it, if it doesn't
  /// fit.
  static func answer<Answer>(
    _ call: ToolCall,
    with read: (ToolCall) throws -> Answer
  ) throws -> Answer {
    do {
      return try read(call)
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
          try report.effects.read(),
          evidence: report.evidence,
          minutes: report.minutes ?? 0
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
  var minutes: Int?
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
    seller took), what mended, and \
    lasting harm that's over. The \
    character has no \
    health number, only the layers \
    listed (what keeps them in the \
    fight): report mending as `heal`, by \
    how much, whichever layer it lands \
    on; a layer \
    gained or lost isn't yours to report. \
    Harm isn't either: dice settle it, \
    the blow named below included. If the \
    story ended any of the lasting harm \
    listed, report `relieve` with its \
    name, but none that begins \
    (`afflict`). \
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
    `leave`). What a pool pays and skills \
    aren't yours to report either (no \
    `spend`, `grow`, `learn`, `forget` \
    or `rate`), nor are items' details, \
    the carrying limit or new needs (no \
    `describe`, `limit` or `need`). A \
    roll that starts with \
    someone's name is theirs, not the \
    character's. Don't judge the \
    story or the rules, and don't count \
    what the text only plans or imagines.

    \(restoring)

    Call `report` with the changes (none \
    if nothing changed), the words that \
    show them, and `minutes`: how long the \
    turn took in the story, by what it \
    tells (0 for a few words or a moment, \
    480 for a night's sleep). The clock \
    says when it began. If turns are \
    listed whose time wasn't counted, add \
    theirs. Only if the \
    text leaves unclear a fact no roll \
    settled, such as which of two items \
    was used, call `ask` instead, with one \
    short question for the player in their \
    language. Once the player's answers \
    settle it, report. \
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
      Lasting harm: \
      \(lasting(turn.conditions))
      \(upkeep(turn.upkeep))
      Pools: \(pools(turn.pools))
      Companions' own things: \
      \(party(turn.party))

      Turns before it whose time wasn't \
      counted: \
      \(turn.untimed.joined(separator: "; "))

      The player: \(turn.message)

      Rolls: \(rolls.joined(separator: "; "))

      The turn as told:
      \(turn.text.joined(separator: "\n\n"))

      The blow it ends on (settled): \
      \(turn.blow ?? "none")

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
    the changes."},
    "minutes": {"type": "integer",
    "minimum": 0,
    "description": "how long the turn \
    took in the story."}},
    "required": ["effects", "evidence",
    "minutes"]}},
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
