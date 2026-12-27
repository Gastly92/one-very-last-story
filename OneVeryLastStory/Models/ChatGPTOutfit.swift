import Foundation

/// The check on a new adventure's starting
/// kit: once the opening is written, a
/// second request shows it to a fresh
/// model call, which lists what the
/// character would have on them that the
/// kit lacks, down to underwear. Its one
/// tool, `complete`, gives only what's
/// missing; the app adds it. A check that
/// fails, or takes longer than the
/// writer's `patience`, leaves the kit as
/// written, so it never holds up an
/// adventure that's ready to open.
extension ChatGPTWriter {
  /// `opening`, with what the check found
  /// missing from its kit added; as it is
  /// if the check couldn't answer, or not
  /// within `patience`.
  func outfitted(
    _ opening: Opening,
    model: String,
    token: String
  ) async -> Opening {
    let found = await withTaskGroup(
      of: [Stack].self
    ) { group in
      group.addTask {
        await lacking(
          in: opening,
          model: model,
          token: token
        )
      }
      group.addTask {
        try? await Task.sleep(for: patience)
        return []
      }
      // Whichever ends first; the other
      // is cancelled.
      let first = await group.next()
      group.cancelAll()
      return first ?? []
    }
    return opening.adding(found)
  }

  /// What the check says `opening`'s kit
  /// lacks; none if it couldn't answer.
  private func lacking(
    in opening: Opening,
    model: String,
    token: String
  ) async -> [Stack] {
    let call = try? await ChatGPT.send(
      try ChatGPT.outfitting(
        opening, model: model, token: token
      ),
      over: transport
    ) { _ in
      // Only its call is the check.
    }
    return call.map(Self.missing) ?? []
  }

  /// What `call` says the kit lacks; none
  /// if it isn't `complete` or doesn't fit
  /// it.
  static func missing(
    _ call: ToolCall
  ) -> [Stack] {
    guard call.name == ChatGPT.complete,
      let kit = try? JSONDecoder().decode(
        Missing.self, from: call.arguments
      )
    else {
      return []
    }
    return kit.missing
  }
}

/// `complete`'s arguments.
private struct Missing: Decodable {
  let missing: [Stack]
}

extension Opening {
  /// This opening with `extra` added to
  /// its kit: only items it doesn't list
  /// yet (whatever their case), with a
  /// name and a count from 1 to
  /// `Stack.most`.
  func adding(_ extra: [Stack]) -> Opening {
    var kit = items
    var names = Set(kit.map(\.item.folded))
    for stack in extra {
      let name = stack.item.folded
      if stack.isCounted, !name.isEmpty,
        names.insert(name).inserted {
        kit.append(stack)
      }
    }
    var opening = self
    opening.items = kit
    return opening
  }
}

private extension String {
  /// Trimmed and lowercased, to compare
  /// item names.
  var folded: String {
    trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    .lowercased()
  }
}

extension ChatGPT {
  /// The kit check's tool's name.
  static let complete = "complete"

  /// The request for the check on
  /// `opening`'s kit.
  static func outfitting(
    _ opening: Opening,
    model: String,
    token: String
  ) throws -> URLRequest {
    let tools = try JSONSerialization
      .jsonObject(
        with: Data(outfitTools.utf8)
      )
    let check: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "the kit's check.",
      "tools": tools,
    ]
    let message = [
      "role": "user",
      "content": kit(opening),
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": outfitRules,
      "input": [message],
      "tools": [check],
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

  /// What the kit check is told, every
  /// request.
  static let outfitRules = """
    You check the starting kit of a new \
    solo tabletop adventure against its \
    opening. The kit must be \
    comprehensive: everything this \
    character would have on them and with \
    them as the story opens. Go through \
    it from the skin out: underwear, \
    every garment, footwear, outerwear \
    and headgear; what's in their pockets \
    and pack; the tools of their trade; \
    food and water; money; keepsakes; and \
    anything the opening shows them \
    having. Keep to the story's world and \
    this character's means.

    List only what's missing, each named \
    once, short and lowercase, in the \
    kit's language, with how many and its \
    place if it isn't in the pack (worn, \
    in a pocket, in hand), and the weight \
    of one of it (0.01 for a coin or a \
    banknote, 0.2 for a phone, 1 for a \
    dagger or a pistol). Don't repeat \
    or rename what the kit already has. \
    If nothing is missing, list nothing. \
    Call `complete` exactly once.
    """

  /// The opening as the kit check sees it.
  static func kit(
    _ opening: Opening
  ) -> String {
    let story = opening.intro
      .joined(separator: "\n\n")
    return """
      The adventure: \(opening.title)

      How it opens:
      \(story)

      The kit: \(items(opening.items)).
      """
  }

  /// The kit check's tool, as the
  /// Responses API takes it.
  static let outfitTools = """
    [{"type": "function", "name": "complete",
    "description": "add what the kit \
    lacks.",
    "parameters": {"type": "object",
    "properties": {
    "missing": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1, "maximum": 999999},
    "place": {"type": "string",
    "description": "where it is, if \
    not in the pack."},
    "weight": {"type": "number",
    "minimum": 0, "description": "what \
    one of it weighs."}},
    "required": ["item", "count"]}}},
    "required": ["missing"]}}]
    """
}
