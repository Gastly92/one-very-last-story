import Foundation

/// The Guardian asking the Joker for help
/// (since 0.15.0), with one tool, `plead`,
/// and the Joker before the judge rules on a
/// life, with `jest`.
extension ChatGPTReviewer {
  func pleading(
    _ plight: Plight
  ) async throws -> String {
    let call = try await consult(
      "the Guardian"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.pleading,
        ChatGPT.plight(plight),
        tools: ChatGPT.pleadTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, with: Self.plea
    )
  }

  func jesting(
    _ trial: Trial
  ) async throws -> Jest {
    let call = try await consult(
      "the Joker"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.jesting,
        ChatGPT.hearing(trial),
        tools: ChatGPT.jestTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, quoted: false, with: Self.jest
    )
  }

  /// What the Guardian asks for in `call`,
  /// or `ToolError` if it isn't `plead` or
  /// asks nothing.
  static func plea(
    _ call: ToolCall
  ) throws -> String {
    guard call.name == ChatGPT.plead else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Pleading.self, from: call.arguments
    )
    guard let text = found?.ask.filled(
      Mischief.length
    ) else {
      throw ToolError.invalid(call.name)
    }
    return text
  }

  /// What the Joker does in `call`, or
  /// `ToolError` if it isn't `jest` or
  /// doesn't fit it.
  static func jest(
    _ call: ToolCall
  ) throws -> Jest {
    guard call.name == ChatGPT.jest else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Jesting.self, from: call.arguments
    )
    guard let found else {
      throw ToolError.invalid(call.name)
    }
    return Jest(
      gust: (found.gust ?? "")
        .cut(to: Mischief.length),
      way: found.bargain?.way
    )
  }
}

/// `plead`'s arguments.
private struct Pleading: Decodable {
  let ask: String
}

/// `jest`'s arguments.
private struct Jesting: Decodable {
  var gust: String?
  var bargain: ToolWay?
}

extension ChatGPT {
  /// The Guardian's tool's name, to ask the
  /// Joker.
  static let plead = "plead"
  /// The Joker's tool's name, before a
  /// ruling.
  static let jest = "jest"

  /// What the Guardian is told when the
  /// player is in trouble.
  static let pleading = """
    You are the Guardian in a solo \
    tabletop adventure: you look out for \
    the player. They're in trouble, and \
    you may ask the Joker, who bends the \
    world, for a little help. Say in `ask` \
    what's wrong and what would be fair, \
    in a sentence or two: a chance they'd \
    have to take themselves, not a rescue. \
    Be honest about what they brought on \
    themselves. Call `plead` exactly once.
    """

  /// The story, as the Guardian sees it
  /// then.
  static func plight(
    _ plight: Plight
  ) -> String {
    let wrong = switch plight.trouble {
    case .wasting:
      "the character is wasting away"
    case .late:
      "time is running out"
    case .stuck:
      "they've been getting nowhere"
    }
    let save = plight.save
    return """
      The story so far:
      \(story(save))

      The character: \(sheet(save))
      \(passing(
        save.lives, at: save.upkeep.clock
      ))

      The trouble: \(wrong).
      """
  }

  /// The Guardian's tool to ask the Joker,
  /// as the Responses API takes it.
  static let pleadTools = """
    [{"type": "function", "name": "plead",
    "description": "ask the Joker for \
    help.",
    "parameters": {"type": "object",
    "properties": {
    "ask": {"type": "string"}},
    "required": ["ask"]}}]
    """

  /// What the Joker is told before the judge
  /// rules.
  static let jesting = """
    You are the Joker in a solo tabletop \
    adventure: part poltergeist, part odd \
    thought in someone's head. The \
    player's character has nothing left, \
    and a judge is about to rule on their \
    life. You decide nothing, and the dice \
    stand, but you may step in first.

    In `gust`, say something that happens \
    at that very moment, in a sentence, in \
    the player's language: a gust of wind \
    toward an awning, the foe's nose \
    starting to bleed, a train whistle \
    that makes everyone look up. It fits \
    what was told, and saves no one by \
    itself. Leave it out if nothing good \
    comes to mind.

    If the Keeper names a way back from \
    death, you may offer the judge a \
    darker one in `bargain`: the same way, \
    made easier or nearer, at a worse \
    price for good (an oath sworn to an \
    evil power, a name nobody will \
    remember, a part of them sold). Give \
    all of it: `how`, what of the same \
    things it still `takes` (the same or \
    fewer, never anything else), the \
    `minutes` (the same or more), and in \
    `leaves` the price. With no way named \
    there's no bargain: never make one up. \
    Only where the world is dark enough \
    for it.

    Call `jest` exactly once.
    """

  /// The Joker's tool before a ruling, as
  /// the Responses API takes it.
  static let jestTools = """
    [{"type": "function", "name": "jest",
    "description": "step in before the \
    judge rules, or don't.",
    "parameters": {"type": "object",
    "properties": {
    "gust": {"type": "string",
    "description": "what happens just \
    then, if anything."},
    "bargain": \(way)}}}]
    """
}
