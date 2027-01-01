/// What the narrator is told of quests, and
/// its `quest` change, as the Responses API
/// takes it.
extension ChatGPT {
  /// Quests, within `instructions`.
  static let questing = """
    Quests come from the app, under \
    Quests. Never make one up, and never \
    make up trouble to fill a quiet turn: \
    with nothing listed, let things be \
    calm, and let the character live in \
    the world.

    What could reach them, tell once, in \
    passing, where it fits the scene, and \
    don't press it. It isn't theirs until \
    the player has them take it: only then \
    `change` with a `quest` whose `what` \
    is "take". Going along with it, or \
    staying to help when it happens around \
    them, is taking it; talking about it \
    isn't. They may walk away from any.

    Those they're on are listed as they \
    know them. You may let the world nudge \
    them toward one now and then, never \
    every turn. When they find out \
    something that matters to one, \
    "learn" it, with a `note` in one \
    sentence of what they know now. Never \
    write in it, or tell the player, what \
    they haven't found out, nor a list of \
    steps to do. "finish" it once what it \
    was about is settled, "drop" it when \
    the player says they let it go.

    What's listed as happening now is \
    happening around them as you tell this \
    turn. What's listed as a sign, show in \
    passing, without saying what it means. \
    News is what came of one without them: \
    let it reach them where it could, as \
    talk, a headline or a face, now or as \
    soon as the scene allows.
    """

  /// The quests of `context`, as the
  /// character knows them at this point of
  /// the turn.
  static func quests(
    _ context: TurnContext
  ) -> String {
    let save = context.staged
    let free = save.plot.at(.open)
    let open = free.map(\.name)
    let heard = free.filter(\.isHeard)
    let lines = [
      listed(
        "They're on",
        save.plot.at(.active)
          .map { taken($0, on: save) }
      ),
      listed(
        "Heard of, not taken",
        heard.map { quest in
          let told = quest.isMet
            ? quest.scene : quest.hook
          return "\(quest.name): \(told)"
        }
      ),
      listed(
        "Let go",
        save.plot.at(.dropped).map(\.name)
      ),
    ]
    + context.pending
      .cues(from: context.save)
      .filter {
        // Taken this turn: it's listed.
        $0.cue != .hook
          || open.contains($0.quest.name)
      }
      .map(told)
    let all = lines.filter { !$0.isEmpty }
    return """
      Quests: \(all.isEmpty
        ? "none"
        : all.joined(separator: "\n"))
      """
  }

  private static func listed(
    _ title: String,
    _ lines: [String]
  ) -> String {
    lines.isEmpty ? "" : """
      \(title):
      \(lines.joined(separator: "\n"))
      """
  }

  /// One they're on, as they know it, and
  /// how far it is.
  private static func taken(
    _ quest: Quest,
    on save: Save
  ) -> String {
    let known = quest.notes
      .joined(separator: " ")
    var facts = ["\(quest.name): \(known)"]
    if let giver = quest.giver {
      facts.append("Asked by \(giver).")
    }
    if let site = quest.site, site.isKnown {
      facts.append("At \(site.place).")
      if let far = save.distance(
        to: site.place
      ), far > 0 {
        facts.append("\(far) min on foot.")
      }
    }
    if let span = quest.span, span.isKnown {
      facts.append(hours(span))
    }
    return facts.joined(separator: " ")
  }

  /// What the app gives to tell now.
  private static func told(
    _ tip: Tip
  ) -> String {
    let quest = tip.quest
    switch tip.cue {
    case .hook:
      let giver = quest.giver.map {
        " (from \($0))"
      } ?? ""
      return """
        Could reach them, \(quest.name)\
        \(giver): \(quest.hook)
        """
    case .sign:
      return """
        A sign here, now: \(quest.sign)
        """
    case .scene:
      return """
        Happening here, now, \
        \(quest.name): \(quest.scene)
        """
    case .news:
      return """
        News, \(quest.name): \
        \(quest.ending)
        """
    }
  }

  /// A quest change's schema (`ToolDeed`).
  static let deed = """
    {"type": "object",
    "description": "for \\"quest\\": one \
    listed under Quests.",
    "properties": {
    "name": {"type": "string",
    "description": "its name, as listed."},
    "what": {"type": "string",
    "enum": ["take", "learn", "finish",
    "drop"]},
    "note": {"type": "string",
    "description": "for \\"learn\\": what \
    they know now, in one sentence."}},
    "required": ["name", "what"]}
    """
}
