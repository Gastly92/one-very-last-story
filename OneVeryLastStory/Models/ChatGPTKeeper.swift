import Foundation

/// The Keeper making sheets on the user's
/// ChatGPT plan (since 0.11.0), with one
/// tool, `make`: a request of its own, apart
/// from its check of a turn, and never told
/// what the player is doing now.
extension ChatGPTReviewer {
  func making(
    _ casting: Casting
  ) async throws -> [Companion] {
    let call = try await consult(
      "the Keeper"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.makingRules,
        ChatGPT.wanted(casting),
        tools: ChatGPT.makeTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, quoted: false, with: Self.sheets
    )
  }

  /// The sheets `call` gives, or
  /// `ToolError` if it isn't `make` or
  /// doesn't fit it.
  static func sheets(
    _ call: ToolCall
  ) throws -> [Companion] {
    guard call.name == ChatGPT.make else {
      throw ToolError.unknown(call.name)
    }
    guard let found = try? JSONDecoder()
      .decode(
        Making.self, from: call.arguments
      )
    else {
      throw ToolError.invalid(call.name)
    }
    return found.sheets.map(\.sheet)
  }
}

/// `make`'s arguments.
private struct Making: Decodable {
  let sheets: [ToolSheet]
}

extension ChatGPT {
  /// The Keeper's tool's name, for sheets.
  static let make = "make"

  /// What the Keeper is told when it makes
  /// sheets.
  static let makingRules = """
    You are the Keeper in a solo tabletop \
    adventure: you make the world and keep \
    it tidy, and take no one's side. Some \
    people in the story need a sheet. Make \
    one for each listed, from what the \
    story has told of them and what \
    someone like that would have here. \
    What the story has told is true: never \
    contradict it.

    \(world)

    Give each one to three layers: what \
    keeps them in the fight, outermost \
    first, each named from the story with \
    how much harm it takes (a leather \
    apron 2, mail 5, a flak vest 4, thick \
    hide 6, a good name 3), the last always \
    something of their own (grit, nerve, \
    hunger, orders). An ordinary person has \
    about 8 in all, a frightened one less, \
    a seasoned fighter 14, a monster as \
    much as the story makes of it. A crowd \
    has one sheet for all of them: make \
    its layers large enough for how many \
    they are, though they'll break long \
    before the last one falls.

    Give each two or three skills that \
    matter most about them, with a number \
    (`bonus`) from -5 to 10: 2 is trained, \
    5 an expert, 10 a legend, and below 0 \
    a weakness, which most have. No pools.

    List what they carry, as much as would \
    ever matter: weapons, what they wear, \
    tools, keys, papers, food, money (as \
    items, named as the story names it), \
    and a small thing that makes them \
    someone. Name each once, short and \
    lowercase, with how many, its place if \
    it isn't in a pack or a pocket, and \
    its weight. If it runs out or needs \
    charging, its note says how long it \
    lasts and how it comes back. For a \
    crowd, count for all \
    of them. Don't repeat what they're \
    already listed with.

    \(concealing)

    Write in the story's language. Call \
    `make` exactly once, with a sheet for \
    everyone listed, by the very name \
    given.
    """

  /// Those who need a sheet, and the story
  /// so far, as the Keeper sees them.
  static func wanted(
    _ casting: Casting
  ) -> String {
    let save = casting.save
    return """
      The story so far:
      \(story(save))

      The journal: \(journal(save.journal))

      Sheets already made: \
      \(party(
        (save.party + save.others)
          .filter(\.isMade)
      ))
      Hidden on them: \
      \(hidden(save.party + save.others))

      Make a sheet for:
      \(casting.people.map(asked)
        .joined(separator: "\n"))
      """
  }

  /// One who needs a sheet: how many, who
  /// they are, and what they have already.
  private static func asked(
    _ one: Companion
  ) -> String {
    let skills = one.traits.map(\.name)
      .joined(separator: ", ")
    return """
      \(one.name) (\(one.count)): \
      \(one.note). Has: \
      \(items(one.items)). \
      Skills: \(skills)
      """
  }

  /// The Keeper's tool for sheets, as the
  /// Responses API takes it.
  static let makeTools = """
    [{"type": "function", "name": "make",
    "description": "give everyone listed \
    their sheet.",
    "parameters": {"type": "object",
    "properties": {
    "sheets": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string",
    "description": "the name given."},
    "layers": {"type": "array",
    "minItems": 1, "maxItems": 3,
    "description": "outermost first.",
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "size": {"type": "integer",
    "minimum": 1, "maximum": 100}},
    "required": ["name", "size"]}},
    "skills": {"type": "array",
    "maxItems": \(Trait.few),
    "items": \(skill)},
    "items": {"type": "array",
    "items": {"type": "object",
    "properties": {
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1, "maximum": 999999},
    "place": {"type": "string",
    "description": "where it is, if \
    not in a pack or a pocket."},
    "weight": {"type": "number",
    "minimum": 0},
    "note": {"type": "string"},
    "hidden": {"type": "integer",
    "minimum": 2, "maximum": 25,
    "description": "how hard it is to \
    find, if it can't be seen. Leave out \
    if it can."},
    "one": {"type": "boolean",
    "description": "in a crowd: only one \
    of them has it."}},
    "required": ["item", "count"]}}},
    "required": ["name", "layers",
    "skills", "items"]}}},
    "required": ["sheets"]}}]
    """
}
