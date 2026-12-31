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
      call, quoted: false, with: Self.review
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
  /// `Refused` if it doesn't fit, quoting
  /// it, unless it's the Keeper's: the
  /// narrator and the player may read that,
  /// and it can name what's hidden.
  static func answer<Answer>(
    _ call: ToolCall,
    quoted: Bool = true,
    with read: (ToolCall) throws -> Answer
  ) throws -> Answer {
    do {
      return try read(call)
    } catch let error as ToolError {
      throw quoted
        ? Refused(error, call: call)
        : Refused(error)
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
          minutes: report.minutes ?? 0,
          asides: Asides(
            wards: (report.defenses ?? [])
              .compactMap(\.ward),
            way: report.way?.way,
            place: report.place
          )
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
  var defenses: [ToolWard]?
  var way: ToolWay?
  var place: String?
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
      What others there have on them: \
      \(party(turn.others))
      Where they are at the end: \
      \(turn.place ?? "not known")
      What's in that place: \
      \(party(turn.spots))
      Hidden: \
      \(hidden(turn.sheets))
      \(passing(
        turn.lives, at: turn.upkeep.clock
      ))

      Turns before it whose time wasn't \
      counted: \
      \(turn.untimed.joined(separator: "; "))

      The player: \(turn.message)

      Rolls: \(rolls.joined(separator: "; "))

      The turn as told:
      \(turn.text.joined(separator: "\n\n"))

      The blow it ends on (settled): \
      \(turn.blow ?? "none")
      Could this turn kill the character: \
      \(turn.isGrave ? "yes" : "no")

      Blows for others, to defend: \
      \(targets(turn.foes))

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
}
