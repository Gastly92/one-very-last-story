import Foundation

/// The Keeper making quests on the user's
/// ChatGPT plan (since 0.16.0), with one
/// tool, `plot`, between turns.
extension ChatGPTReviewer {
  func plotting(
    _ save: Save
  ) async throws -> [Quest] {
    let call = try await consult(
      "the Keeper"
    ) { model, token in
      try ChatGPT.consulting(
        ChatGPT.plottingRules,
        ChatGPT.ground(save),
        tools: ChatGPT.plotTools,
        model: model,
        token: token
      )
    }
    return try Self.answer(
      call, quoted: false
    ) { call in
      try Self.quests(call, in: save)
    }
  }

  /// The quests `call` gives for `save`, or
  /// `ToolError` if it isn't `plot` or
  /// doesn't fit it.
  static func quests(
    _ call: ToolCall,
    in save: Save
  ) throws -> [Quest] {
    guard call.name == ChatGPT.plot else {
      throw ToolError.unknown(call.name)
    }
    let found = try? JSONDecoder().decode(
      Plotting.self, from: call.arguments
    )
    guard let found else {
      throw ToolError.invalid(call.name)
    }
    return found.quests.compactMap {
      $0.quest(in: save)
    }
  }
}

/// `plot`'s arguments.
private struct Plotting: Decodable {
  let quests: [ToolQuest]
}

extension ChatGPT {
  /// The Keeper's tool's name, for quests.
  static let plot = "plot"

  /// What the Keeper is told when it makes
  /// quests.
  static let plottingRules = """
    You are the Keeper in a solo tabletop \
    adventure: you make the world and keep \
    it tidy, and take no one's side. Say \
    what's going on in it that the \
    player's character may take up, or \
    not: a quest. Give one, or two if the \
    story has room.

    \(world)

    If the story has offered the character \
    something to do that isn't among the \
    quests listed, make that one first, \
    whole. Otherwise make what would be \
    going on around there anyway, out of \
    who and what the story has: a missing \
    brother, a ship that sails without its \
    papers, a strike at the mill, a signal \
    from a dead station. Small ones are \
    fine. Vary them: not every quest is a \
    fight, a danger or an errand. What the \
    story has told is true: never \
    contradict it.

    Give each:
    - `name`: short, as the character \
    would call it.
    - `truth`: what's really going on, \
    with who wants what and what would \
    settle it. Only you read it.
    - `hook`: how the character could hear \
    of it, in a sentence or two: someone \
    asks, a poster, talk at the next \
    table. `giver` is who asks, if anyone \
    does. If it can be heard of in one \
    place only, name that in `heard_at`.
    - `place`: where it happens, by the \
    very name of a place they know, or a \
    new one's short name; and `minutes`, \
    how far that is on foot from where \
    they are now.
    - If it has a time: `starts_in`, how \
    many minutes from now, and `lasts`, \
    how many minutes it goes on. For \
    something to be done before a time, \
    start at 0 and last until then. Leave \
    them enough time to get there. \
    Leave both out if it can wait.
    - `tells`: whether whoever hears the \
    hook learns the "place", the "time", \
    or both.
    - For what happens at its time: \
    `scene`, what the character sees of it \
    if they're there then, and `sign`, \
    what shows there in the two hours \
    before (stalls closing early, a street \
    gone quiet). Such a thing can have no \
    hook, and just find them.
    - `ending`: what comes of it if nobody \
    does anything, as people would tell it \
    afterward. Needed if it has a time.

    `name`, `hook`, `sign`, `scene` and \
    `ending` reach the player: put nothing \
    of the `truth` in them that can't be \
    seen or heard, and never name what's \
    listed as hidden. Don't make it easy \
    or hard for the player, and don't say \
    how to do it.

    Write in the story's language. Call \
    `plot` exactly once.
    """

  /// The story and what's going on in it, as
  /// the Keeper sees them.
  static func ground(
    _ save: Save
  ) -> String {
    let past = save.plot.quests
      .filter { !$0.isLive }
      .map(\.name)
    return """
      The story so far:
      \(story(save))

      The character: \(sheet(save))

      The journal: \(journal(save.journal))

      Hidden: \(hidden(
        save.party + save.others
          + save.world.places
          .flatMap(\.spots)
      ))
      Places they know: \
      \(save.world.places.filter(\.isSeen)
        .map(\.name)
        .joined(separator: "; "))

      \(afoot(save))
      Quests that are over: \
      \(past.joined(separator: "; "))
      """
  }

  /// What's going on, for the Keeper.
  static func afoot(
    _ save: Save
  ) -> String {
    let lines = save.plot.quests
      .filter(\.isLive)
      .map { quest in
        let place = quest.site.map {
          " At: \($0.place)."
        } ?? ""
        let time = quest.span.map {
          " " + hours($0)
        } ?? ""
        return """
          \(quest.name): \(quest.truth)\
          \(place)\(time)
          """
      }
    return """
      Afoot: \(lines.isEmpty
        ? "nothing"
        : lines.joined(separator: "\n"))
      """
  }

  /// `span` by the story's clock.
  static func hours(
    _ span: Quest.Span
  ) -> String {
    """
    From \(time(span.from)) until \
    \(time(span.until)).
    """
  }

  /// The Keeper's tool for quests, as the
  /// Responses API takes it.
  static let plotTools = """
    [{"type": "function", "name": "plot",
    "description": "give what's going on \
    that the character may take up.",
    "parameters": {"type": "object",
    "properties": {
    "quests": {"type": "array",
    "maxItems": 2,
    "items": {"type": "object",
    "properties": {
    "name": {"type": "string"},
    "truth": {"type": "string"},
    "giver": {"type": "string"},
    "hook": {"type": "string"},
    "heard_at": {"type": "string",
    "description": "only if it can be \
    heard of in one place: its name."},
    "place": {"type": "string"},
    "minutes": {"type": "integer",
    "minimum": 0,
    "description": "how far the place is \
    on foot."},
    "tells": {"type": "array",
    "items": {"type": "string",
    "enum": ["place", "time"]},
    "description": "what the hook \
    tells."},
    "starts_in": {"type": "integer",
    "minimum": 0},
    "lasts": {"type": "integer",
    "minimum": 1,
    "description": "only if it has a \
    time."},
    "sign": {"type": "string"},
    "scene": {"type": "string"},
    "ending": {"type": "string"}},
    "required": ["name", "truth"]}}},
    "required": ["quests"]}}]
    """
}
