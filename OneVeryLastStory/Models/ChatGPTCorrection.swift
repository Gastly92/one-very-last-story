import Foundation

extension ChatGPTModel {
  /// Asks ChatGPT, once, to correct a
  /// finished turn its review read
  /// differently: one streamed, unstored
  /// request whose one tool call
  /// (`correct`) gives the narrator's
  /// changes and, if it rewrites it, the
  /// text. Rolls and their costs stay.
  func correct(
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String
  ) async throws -> Correction {
    let token = try await access.token()
    let model = try await slug(token)
    let call = try await ChatGPT.send(
      try ChatGPT.correction(
        context,
        reviewed: reviewed,
        evidence: evidence,
        model: model,
        token: token
      ),
      over: transport
    ) { _ in
      // Only its call is the correction.
    }
    guard let call else {
      throw ReviewError.noCall
    }
    return try Self.correction(
      call, of: context
    )
  }

  /// The correction `call` gives, or
  /// `ToolError` if it isn't `correct` or
  /// doesn't fit it. With no text, the
  /// draft's stays.
  static func correction(
    _ call: ToolCall,
    of context: TurnContext
  ) throws -> Correction {
    guard call.name == ChatGPT.correct else {
      throw ToolError.unknown(call.name)
    }
    let fix = try? JSONDecoder().decode(
      Fix.self, from: call.arguments
    )
    guard let fix else {
      throw ToolError.invalid(call.name)
    }
    let effects = try fix.effects.map {
      try $0.effect()
    }
    let text = paragraphs(fix.text)
    let kept = Correction.keeping(context)
    return Correction(
      effects: effects,
      text: text.isEmpty ? kept.text : text
    )
  }

  /// `text`'s paragraphs: split at blank
  /// lines, trimmed, empty ones dropped.
  static func paragraphs(
    _ text: String?
  ) -> [String] {
    (text ?? "")
      .components(separatedBy: "\n\n")
      .map {
        $0.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
      }
      .filter { !$0.isEmpty }
  }
}

/// `correct`'s arguments.
private struct Fix: Decodable {
  let effects: [ToolEffect]
  var text: String?
}

extension ChatGPT {
  /// The narrator's correcting tool.
  static let correct = "correct"

  /// The request for the narrator's
  /// correction of `context`'s draft,
  /// which the review read as `reviewed`
  /// in `evidence`.
  static func correction(
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String,
    model: String,
    token: String
  ) throws -> URLRequest {
    let functions = try JSONSerialization
      .jsonObject(
        with: Data(correctTools.utf8)
      )
    let fix: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the turn's "
        + "correction.",
      "tools": functions,
    ]
    let message = [
      "role": "user",
      "content": try mismatch(
        context,
        reviewed: reviewed,
        evidence: evidence
      ),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": correcting,
      "input": [message],
      "tools": [fix],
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

  /// What the narrator is told when it
  /// corrects a turn.
  static let correcting = """
    You narrate a solo tabletop adventure. \
    An independent check of the turn you \
    just told read different changes to \
    the character from the ones you made. \
    Correct the turn once, so that its text \
    and your changes show the same thing: \
    fix the changes if they were wrong, \
    rewrite the text if it was wrong or \
    unclear, or both. The check can be \
    wrong too: if your changes are right, \
    make the text show them plainly.

    The rolls, their results and their \
    costs are settled: keep them and what \
    they decided, and don't invent new \
    events to justify a change. Name items \
    as the character's items do.

    Call `correct` once, with all your \
    changes for the turn (not the roll \
    costs), and the turn's whole text if \
    you change it, in the player's \
    language, with a blank line between \
    paragraphs. Leave the text out to keep \
    it as told.
    """

  /// The turn as the narrator corrects it:
  /// the story so far, the character
  /// before the turn, what the player did,
  /// the rolls and their costs, its
  /// changes and text, and the check's
  /// reading. Changes are in the tools'
  /// JSON, as `correct` takes them.
  static func mismatch(
    _ context: TurnContext,
    reviewed: [Effect],
    evidence: String
  ) throws -> String {
    let save = context.save
    let pending = context.pending
    let stages = pending.stages
    let costs = try json(
      stages.filter(\.isCost)
        .flatMap(\.effects)
    )
    let own = try json(
      stages.filter { !$0.isCost }
        .flatMap(\.effects)
    )
    let read = try json(reviewed)
    let rolls = pending.rolls.map(\.summary)
    let text = pending.draft?.text ?? []
    return """
      The story so far:
      \(story(save))

      The character before the turn: \
      health \(save.health) of \
      \(save.maxHealth), gold \
      \(save.gold), items: \
      \(items(save)).

      The player: \(pending.message)

      Rolls: \(rolls.joined(separator: "; "))
      Roll costs (settled): \(costs)

      Your changes: \(own)

      The turn as you told it:
      \(text.joined(separator: "\n\n"))

      The check read these changes: \
      \(read)
      In these words: \(evidence)
      """
  }

  /// `effects` as the tools write them.
  private static func json(
    _ effects: [Effect]
  ) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let data = try encoder.encode(
      effects.map(ToolEffect.init)
    )
    return String(
      bytes: data, encoding: .utf8
    ) ?? "[]"
  }

  /// The narrator's correcting tool, as
  /// the Responses API takes it.
  static let correctTools = """
    [{"type": "function", "name": "correct",
    "description": "correct the turn: all \
    your changes, and its text if it \
    changes.",
    "parameters": {"type": "object",
    "properties": {
    "effects": {"type": "array",
    "description": "all your changes for \
    the turn, without the roll costs.",
    "items": \(change)},
    "text": {"type": "string",
    "description": "the turn's whole text, \
    corrected. Leave out to keep it."}},
    "required": ["effects"]}}]
    """
}
