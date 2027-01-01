import Foundation

/// The judge's ruling on a character with
/// nothing left in any layer (since 0.9.0),
/// with one tool, `sentence`.
extension ChatGPTReviewer {
  func sentence(
    _ trial: Trial
  ) async throws -> Fate {
    let call = try await consult(
      "the judge"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.sentencing,
        ChatGPT.hearing(trial),
        tools: ChatGPT.sentenceTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call
    ) {
      try Self.fate(
        $0,
        way: trial.way,
        bargain: trial.jest.way
      )
    }
  }

  /// The ruling `call` gives, or
  /// `ToolError` if it isn't `sentence` or
  /// doesn't fit it. A lasting harm that
  /// can't be used is left out. The judge
  /// can only allow the `way` back the
  /// Keeper named, or the Joker's darker
  /// one, as it stands.
  static func fate(
    _ call: ToolCall,
    way: Way? = nil,
    bargain: Way? = nil
  ) throws -> Fate {
    guard call.name == ChatGPT.sentence
    else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Sentence.self, from: call.arguments
    )
    switch found?.fate ?? "" {
    case "spared":
      return Fate(
        isDead: false,
        reason: found?.reason ?? "",
        condition: found?.condition?
          .condition
      )
    case "final":
      return Fate(
        isDead: true,
        reason: found?.reason ?? ""
      )
    case "reachable" where way != nil:
      return Fate(
        isDead: true,
        reason: found?.reason ?? "",
        way: way
      )
    case "bargain" where bargain != nil:
      return Fate(
        isDead: true,
        reason: found?.reason ?? "",
        way: bargain
      )
    default:
      throw ToolError.invalid(call.name)
    }
  }
}

/// `sentence`'s arguments.
private struct Sentence: Decodable {
  let fate: String
  var reason: String?
  var condition: ToolCondition?
}

extension ChatGPT {
  /// The judge's tool's name, for a life.
  static let sentence = "sentence"

  /// What the judge is told when a
  /// character has nothing left.
  static let sentencing = """
    You are the judge in a solo tabletop \
    adventure. The player's character has \
    nothing left to keep them in the \
    fight, and you alone decide whether \
    they die. The dice are settled: don't \
    question them.

    Rule "spared" and they live, barely, \
    with a harm that lasts; rule "final" \
    and they're dead for good. If the \
    Keeper names a way back, you may rule \
    "reachable" instead: they die, but \
    others, or they themselves, may try \
    it. Allow it where the death was \
    earned but the story isn't done with \
    them; you can't change its terms or \
    make one up, and with none named, \
    never rule it. The Joker may offer a \
    darker way, easier but at a worse \
    price: it's there to tempt you. Rule \
    "bargain" to allow that one in its \
    place, if the story would be better \
    for it. Death is rare \
    and earned. Weigh what the player did, \
    what they were warned of and what it \
    was for. Bad luck in a brave or \
    sensible fight speaks for them. A \
    reckless act for no reason speaks \
    against them, whatever anyone pleads: \
    nobody walks away from jumping off a \
    tower for fun. The Guardian's plea is \
    on their side; hear it, but you \
    decide. If the Joker had something \
    happen just then, it did: weigh what \
    it could have changed.

    Give your `reason` in a sentence, in \
    the player's language: they'll read \
    it. If you spare them, give the \
    `condition` that stays with them, \
    fitting what happened (a deep wound, \
    burns, a broken oath): a name, a small \
    die, how many minutes between its \
    rolls, long enough that they can find \
    help first (several hours at least), \
    and what would end it.

    Call `sentence` exactly once.
    """

  /// The turn as the judge hears it.
  static func hearing(
    _ trial: Trial
  ) -> String {
    let dice = trial.hits.map(\.summary)
      .joined(separator: "; ")
    return """
      The story so far:
      \(story(trial.save))

      The player: \(trial.message)

      The turn as told:
      \(trial.text.joined(
        separator: "\n\n"
      ))

      The harm: \(dice)
      It left nothing in any layer.

      The Guardian's plea: \(trial.plea)

      The way back the Keeper names: \
      \(trial.way.map(terms) ?? "none")
      \(stepping(trial.jest))
      """
  }

  /// What the Joker did, as the judge hears
  /// it; empty if nothing.
  private static func stepping(
    _ jest: Jest
  ) -> String {
    let gust = jest.gust.isEmpty
      ? nil : """
        Just then: \(jest.gust)
        """
    let offer = jest.way.map {
      "The Joker's bargain: \(terms($0))"
    }
    return [gust, offer].compactMap(\.self)
      .joined(separator: "\n")
  }

  /// The judge's tool for a life, as the
  /// Responses API takes it.
  static let sentenceTools = """
    [{"type": "function",
    "name": "sentence",
    "description": "rule on the \
    character's life.",
    "parameters": {"type": "object",
    "properties": {
    "reason": {"type": "string",
    "description": "why, in a sentence."},
    "fate": {"type": "string",
    "enum": ["spared", "reachable",
    "bargain", "final"],
    "description": "reachable only if the \
    Keeper names a way back; bargain only \
    if the Joker offers one."},
    "condition": \(condition)},
    "required": ["reason", "fate"]}}]
    """
}
