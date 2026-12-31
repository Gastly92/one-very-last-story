import Foundation

extension ChatGPTReviewer {
  /// The ruling `call` gives, or
  /// `ToolError` if it isn't `rule` or
  /// doesn't fit it.
  static func ruling(
    _ call: ToolCall
  ) throws -> Ruling {
    guard call.name == ChatGPT.rule else {
      throw ToolError.unknown(call.name)
    }
    let pick = try? JSONDecoder().decode(
      Pick.self, from: call.arguments
    )
    switch pick?.keep ?? "" {
    case "story":
      return .narrator
    case "check":
      return .review
    default:
      throw ToolError.invalid(call.name)
    }
  }
}

/// `rule`'s arguments. Its reason only
/// helps the judge think.
private struct Pick: Decodable {
  let keep: String
}

extension ChatGPT {
  /// The judge's tool's name.
  static let rule = "rule"

  /// The request for the judge's ruling on
  /// `dispute`.
  static func judging(
    _ dispute: Dispute,
    model: String,
    token: String
  ) throws -> URLRequest {
    let tools = try JSONSerialization
      .jsonObject(
        with: Data(judgeTools.utf8)
      )
    let judge: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the turn's ruling.",
      "tools": tools,
    ]
    let message = [
      "role": "user",
      "content": try disagreement(dispute),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": judgingRules,
      "input": [message],
      "tools": [judge],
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

  /// What the judge is told, every request.
  static let judgingRules = """
    You settle one turn of a solo tabletop \
    adventure before it's saved. The \
    story's narrator and a check that read \
    the turn as told disagree about what \
    it changed for the character, and a \
    correction didn't settle it. Read the \
    turn as told and decide which list of \
    changes it shows better: items gained, \
    used or lost (money is items), what \
    mended (`heal`, of the layers listed, \
    which stand in for health; a layer \
    gained or lost is the narrator's and \
    isn't in question), and lasting harm \
    that's over (`relieve`; what begins \
    and what harm is done aren't in \
    question), needs met and pools \
    refilled (`restore`: a need by how \
    far, 1 to \(Need.whole), a pool by \
    whether it was; the app refills those \
    that come back by themselves, so a \
    `restore` of one is right only if \
    something else refilled it too), \
    including what a roll cost. Where \
    things are doesn't matter, nor do \
    companions' own things (changes with \
    `who`, `join`, `leave`) or skills and \
    what pools pay (`spend`, `grow`, \
    `learn`, `forget`, `rate`), items' \
    details, the carrying limit or new \
    needs (`describe`, `limit`, `need`). \
    What's under Hidden is on someone, or \
    in the place, and no one found it: a \
    reading that has it gained is wrong. \
    Keep "story" for the narrator's \
    changes, or "check" for the check's. \
    If both fit, keep "story". Call `rule` \
    exactly once.
    """

  /// The turn as the judge sees it: as the
  /// check read it, then both readings in
  /// the tools' JSON.
  static func disagreement(
    _ dispute: Dispute
  ) throws -> String {
    let turn = dispute.turn
    let rolls = turn.rolls.map(\.summary)
    let told = try json(dispute.told)
    let read = try json(dispute.read)
    return """
      The character before the turn: \
      layers \(layers(turn.layers)), \
      items: \
      \(items(turn.items)).
      Lasting harm: \
      \(lasting(turn.conditions))
      \(upkeep(turn.upkeep))
      Pools: \(pools(turn.pools))
      What others there have on them: \
      \(party(turn.party + turn.others))
      What's in that place: \
      \(party(turn.spots))
      Hidden: \
      \(hidden(turn.sheets))

      The player: \(turn.message)
      The player's answers to the \
      check's questions: \
      \(turn.answers.joined(separator: "; "))

      Rolls: \(rolls.joined(separator: "; "))

      The turn as told:
      \(turn.text.joined(separator: "\n\n"))

      The narrator's changes: \(told)
      The check's changes: \(read)
      The check's evidence: \
      \(dispute.evidence)
      """
  }

  /// The judge's tool, as the Responses
  /// API takes it.
  static let judgeTools = """
    [{"type": "function", "name": "rule",
    "description": "keep the changes the \
    turn as told shows better.",
    "parameters": {"type": "object",
    "properties": {
    "keep": {"type": "string",
    "enum": ["story", "check"]},
    "reason": {"type": "string",
    "description": "the words that \
    decide it."}},
    "required": ["keep", "reason"]}}]
    """
}
