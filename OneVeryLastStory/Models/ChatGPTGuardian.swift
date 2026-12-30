import Foundation

/// The Guardian on the user's ChatGPT plan
/// (since 0.9.0): asked beside the review
/// when the character may be hurt, with
/// one tool, `defend`.
extension ChatGPTReviewer {
  func guarding(
    _ peril: Peril
  ) async throws -> Guarding {
    let call = try await consult(
      "the Guardian"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.guarding,
        ChatGPT.danger(peril),
        tools: ChatGPT.guardianTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(call) {
      try Self.guarding($0, for: peril)
    }
  }

  /// The defense `call` gives against
  /// `peril`, or `ToolError` if it isn't
  /// `defend` or doesn't fit it.
  static func guarding(
    _ call: ToolCall,
    for peril: Peril
  ) throws -> Guarding {
    guard call.name == ChatGPT.defend else {
      throw ToolError.unknown(call.name)
    }
    guard let found = try? JSONDecoder()
      .decode(
        Shield.self, from: call.arguments
      )
    else {
      throw ToolError.invalid(call.name)
    }
    return Guarding(
      defense: try peril.blow.map { _ in
        try found.defense()
      },
      others: found.others?
        .compactMap(\.ward),
      stops: found.stops ?? [],
      plea: found.plea ?? ""
    )
  }
}

/// `defend`'s arguments.
private struct Shield: Decodable {
  var layer: String?
  var answer: String?
  var die: Int?
  var stops: [Guarding.Stop]?
  var plea: String?
  var others: [ToolWard]?

  /// How the blow is met.
  func defense() throws -> Defense {
    guard let layer,
      let how = Defense.Answer(answer, die)
    else {
      throw ToolError.invalid(
        ChatGPT.defend
      )
    }
    return Defense(layer: layer, answer: how)
  }
}

extension ChatGPT {
  /// The Guardian's tool's name.
  static let defend = "defend"

  /// What the Guardian is told, every
  /// request.
  static let guarding = """
    You are the Guardian in a solo \
    tabletop adventure: you look out for \
    the player's character when something \
    hurts them. You don't change the \
    story, and you don't judge how the \
    player plays (someone else does): you \
    say, fairly, what the character has \
    against what's coming.

    If a blow is coming, answer with the \
    layer that meets it, by its name, and \
    how:
    "die" if it takes some off: a defense \
    die, 4 for a little, 6 or 8 for what's \
    made for this, 10 or 12 for the best \
    there is.
    "through" if it doesn't slow it at \
    all, as a coat against an arrow: the \
    blow goes on to the next layer in, \
    with no defense.
    "immune" if this can't hurt it, as a \
    rubber suit against a shock or a rock \
    creature in lava.
    Go by what each layer is, by its name, \
    and by what the character wears and \
    holds. Usually it's the outermost \
    layer that fits what's coming, but \
    fear goes past armor to the nerve, and \
    a scandal to the good name. A layer at \
    0 is broken and meets nothing.

    You look out for those who travel with \
    the character too. For each of them a \
    blow is coming at, listed under The \
    others, give the same in `others`, by \
    their name and one of their own \
    layers.

    Under `stops`, list any of the lasting \
    harm that a layer keeps off \
    completely, by both names (freezing, \
    by a heated suit). Most aren't. A \
    need left too long, like hunger, is \
    listed with it.

    In `plea`, say in a sentence or two \
    why the character should live, in case \
    this kills them: what they did, what \
    they were warned of, what it was for. \
    A judge reads it. Be honest: say so if \
    there's no good reason.

    Call `defend` exactly once.
    """

  /// What's coming, and what the character
  /// has, as the Guardian sees it.
  static func danger(
    _ peril: Peril
  ) -> String {
    let harm = peril.conditions
    return """
      The character: layers \
      \(layers(peril.layers)), items: \
      \(items(peril.items)).
      Lasting harm: \
      \(harm.map(\.name).joined(
        separator: "; "
      ))

      The player: \(peril.message)

      The turn as told:
      \(peril.text.joined(
        separator: "\n\n"
      ))

      The blow: \
      \(peril.blow ?? "none this turn")

      The others: \
      \(targets(peril.others))
      """
  }

  /// The Guardian's tool, as the Responses
  /// API takes it.
  static let guardianTools = """
    [{"type": "function", "name": "defend",
    "description": "what the character has \
    against what's coming.",
    "parameters": {"type": "object",
    "properties": {
    "layer": {"type": "string",
    "description": "the layer that meets \
    the blow. Leave out with no blow."},
    "answer": {"type": "string",
    "enum": ["die", "through", "immune"],
    "description": "how it meets it. Leave \
    out with no blow."},
    "die": {"type": "integer",
    "enum": [4, 6, 8, 10, 12, 20],
    "description": "for die: the defense \
    die's sides."},
    "stops": {"type": "array",
    "description": "lasting harm a layer \
    keeps off completely.",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string",
    "description": "the lasting harm."},
    "layer": {"type": "string"}},
    "required": ["name", "layer"]}},
    "others": \(wards),
    "plea": {"type": "string",
    "description": "why they should live, \
    in case this kills them."}},
    "required": ["plea"]}}]
    """
}
