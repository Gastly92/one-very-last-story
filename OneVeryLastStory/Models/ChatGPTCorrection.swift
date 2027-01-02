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
  /// doesn't fit it. A rewrite gives the
  /// text in its parts between rolls
  /// (`ChatGPT.parts`), so each roll keeps
  /// its place between them. With no text,
  /// the draft's stays.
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
    // What they did about a quest stands.
    let effects = try fix.effects.read()
      .filter { !$0.isDeed }
    let kept = Correction(
      effects: effects,
      text: Correction.keeping(context).text,
      gist: fix.summary,
      met: fix.met?.map(\.figure),
      paid: fix.paid
    )
    guard let rewrite = fix.text else {
      return kept
    }
    let pending = context.pending
    let cuts = ChatGPT.cuts(pending)
    guard rewrite.count == cuts.count + 1
    else {
      throw ToolError.invalid(call.name)
    }
    let parts = rewrite.map(\.paragraphs)
    let text = parts.flatMap(\.self)
    guard !text.isEmpty else {
      return kept
    }
    // Each cut now falls after the
    // paragraphs of the parts before it.
    var told = 0
    var moved: [Int: Int] = [:]
    for (cut, part) in zip(cuts, parts) {
      told += part.count
      moved[cut] = told
    }
    let count = kept.text.count
    return Correction(
      effects: effects,
      text: text,
      places: pending.rolls.map {
        moved[min($0.place, count)] ?? 0
      },
      gist: fix.summary,
      met: fix.met?.map(\.figure),
      paid: fix.paid
    )
  }
}

/// `correct`'s arguments.
private struct Fix: Decodable {
  let effects: [ToolEffect]
  /// Who gave what of them.
  var paid: [Payment] {
    effects.compactMap(\.payment)
  }
  var text: [String]?
  var summary: String?
  var met: [ToolFigure]?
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
    events to justify a change. So is the \
    blow the turn ends on, if it has one: \
    keep the text ending on it, and don't \
    say how much it hurts. Name items as \
    the character's items do.

    The turn's text comes in parts split \
    at its rolls, and each roll shows \
    between its parts, so tell nothing in \
    a part that a later roll decides.

    Call `correct` once, with all your \
    changes for the turn (not the roll \
    costs), and the turn's whole text if \
    you change it: one entry per part, in \
    order, in the player's language, with \
    a blank line between paragraphs. Where \
    a gain keeps its giver, keep its \
    `from`. Leave \
    the text out to keep it as told. If \
    your correction changes what the \
    turn's summary should say, give the \
    new `summary` too. If it changes who \
    or what the turn met, or how things \
    stand with them, give `met` again: \
    it replaces all of the turn's journal \
    entries, and an empty list drops them.
    """

  /// The turn as the narrator corrects it:
  /// the story so far, the character
  /// before the turn, what the player did
  /// and answered the check, the rolls and
  /// their costs, its changes, its text in
  /// parts between the rolls, and the
  /// check's reading. Changes are in the
  /// tools' JSON, as `correct` takes them.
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
        .flatMap(\.effects),
      paid: pending.paid
    )
    let read = try json(reviewed)
    let rolls = pending.rolls.map(\.summary)
    let answers = pending.answers
      .joined(separator: "; ")
    let split = parts(pending)
    return """
      The story so far:
      \(story(save))

      The character before the turn: \
      \(sheet(save))

      The player: \(pending.message)
      The player's answers to the \
      check's questions: \(answers)

      Rolls: \(rolls.joined(separator: "; "))
      Roll costs (settled): \(costs)

      The blow it ends on (settled): \
      \(blows(pending.draft))

      Your changes: \(own)
      Your summary of the turn: \
      \(pending.draft?.gist ?? "")
      Your journal entries for the turn: \
      \(journal(pending.draft?.met ?? []))

      The turn as you told it, in \
      \(split.count) parts split at its \
      rolls:
      \(split.joined(separator: "\n\n"))

      The check read these changes: \
      \(read)
      In these words: \(evidence)
      """
  }

  /// Where the draft's text is cut for its
  /// rolls: each roll's place (the end for
  /// one after the text), once each, in
  /// order.
  static func cuts(
    _ pending: Pending
  ) -> [Int] {
    let count = pending.draft?.text.count
      ?? 0
    let places = pending.rolls.map {
      min($0.place, count)
    }
    return Set(places).sorted()
  }

  /// The draft's text in parts, one per
  /// stretch between cuts, each headed by
  /// its number and followed by the rolls
  /// at its cut.
  static func parts(
    _ pending: Pending
  ) -> [String] {
    let text = pending.draft?.text ?? []
    let marks = cuts(pending)
    let bounds = zip(
      [0] + marks, marks + [text.count]
    )
    let numbered = bounds.enumerated()
    return numbered.map { slot, bound in
      let (start, end) = bound
      var lines = ["Part \(slot + 1):"]
      lines += text[start..<end]
      if slot < marks.count {
        lines += pending.rolls.filter {
          min($0.place, text.count) == end
        }
        .map { "(\($0.summary))" }
      }
      return lines.joined(separator: "\n\n")
    }
  }

  /// `effects` as the tools write them.
  static func json(
    _ effects: [Effect],
    paid: [Payment] = []
  ) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let own = effects.filter {
      !$0.isInner && !$0.isDeed
    }
    let data = try encoder.encode(
      ToolEffect.list(own, paid)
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
    "text": {"type": "array",
    "items": {"type": "string"},
    "description": "the turn's whole text, \
    corrected: one entry per part, in \
    order, as many as it has. Leave out \
    to keep it."},
    "summary": {"type": "string",
    "description": "the turn's summary, \
    only if the correction changes it."},
    "met": {"type": "array",
    "description": "the turn's journal \
    entries, all of them, only if the \
    correction changes them.",
    "items": \(figure)}},
    "required": ["effects"]}}]
    """
}
