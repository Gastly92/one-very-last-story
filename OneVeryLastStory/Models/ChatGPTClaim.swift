import Foundation

/// The judge's word on a plan that would
/// end a foe outright (since 0.11.0), when
/// the narrator says it does and the Keeper
/// doesn't, with one tool, `decide`.
extension ChatGPTReviewer {
  func finishing(
    _ claim: Claim
  ) async throws -> Bool {
    let call = try await consult(
      "the judge"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.claiming,
        ChatGPT.plan(claim),
        tools: ChatGPT.claimTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, with: Self.isEnd
    )
  }

  /// Whether `call` says the plan ends
  /// them, or `ToolError` if it isn't
  /// `decide` or doesn't fit it.
  static func isEnd(
    _ call: ToolCall
  ) throws -> Bool {
    guard call.name == ChatGPT.decide else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Decision.self, from: call.arguments
    )
    switch found?.defense ?? "" {
    case "none":
      return true
    case "some":
      return false
    default:
      throw ToolError.invalid(call.name)
    }
  }
}

/// `decide`'s arguments.
private struct Decision: Decodable {
  let defense: String
}

extension ChatGPT {
  /// The judge's tool's name, for a plan.
  static let decide = "decide"

  /// What the judge is told of such a plan.
  static let claiming = """
    You are the judge in a solo tabletop \
    adventure. The narrator says the \
    player's plan left a foe no defense, \
    so that one blow ends it. The Keeper, \
    who speaks for the foe, disagrees. \
    You decide.

    Say "none" if the plan truly left them \
    no defense: they didn't see it coming, \
    couldn't answer it, and what they wear \
    or are wouldn't stop it. A clever idea \
    that the story bears out earns this, \
    whatever their layers say. Say "some" \
    if anything stood in the way: they \
    were alert, others were watching, the \
    plan leaned on something not there or \
    only said that it works. Then the blow \
    is rolled like any other.

    Call `decide` exactly once.
    """

  /// The turn, and whom it would end, as
  /// the judge hears it.
  static func plan(
    _ claim: Claim
  ) -> String {
    """
    The story so far:
    \(story(claim.save))

    The player: \(claim.message)

    The turn as told:
    \(claim.text.joined(
      separator: "\n\n"
    ))

    The foe and the blow: \
    \(targets([claim.target]))
    """
  }

  /// The judge's tool for a plan, as the
  /// Responses API takes it.
  static let claimTools = """
    [{"type": "function", "name": "decide",
    "description": "rule on the plan.",
    "parameters": {"type": "object",
    "properties": {
    "reason": {"type": "string",
    "description": "why, in a sentence."},
    "defense": {"type": "string",
    "enum": ["none", "some"],
    "description": "what the plan left \
    them."}},
    "required": ["reason", "defense"]}}]
    """
}
