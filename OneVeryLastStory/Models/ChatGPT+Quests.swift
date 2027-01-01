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
    let old = context.save
    let turn = context.pending
    var save = context.staged
    let told = try? old.hearing(turn)
      .applying(turn.effects)
    save.plot = told?.plot ?? save.plot
    let free = save.plot.at(.open)
    let open = free.map(\.name)
    // What's new is told as such below.
    let heard = old.plot.quests.filter {
      open.contains($0.name)
        && !$0.notes.isEmpty
    }
    let lines = [
      listed(
        "They're on",
        save.plot.at(.active)
          .map { taken($0, on: save) }
      ),
      listed(
        "Heard of, not taken",
        heard.map(known)
      ),
      listed(
        "Let go",
        save.plot.at(.dropped).map(\.name)
      ),
    ]
    + turn.cues(from: old)
      .filter {
        // Taken this turn: it's listed.
        $0.cue != .hook
          || open.contains($0.quest.name)
      }
      .map(line)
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

  /// What they know of one.
  private static func known(
    _ quest: Quest
  ) -> String {
    let notes = quest.notes
      .joined(separator: " ")
    return "\(quest.name): \(notes)"
  }

  /// One they're on, as they know it, and
  /// how far it is.
  private static func taken(
    _ quest: Quest,
    on save: Save
  ) -> String {
    var facts = [known(quest)]
    if let giver = quest.asker {
      facts.append("Asked by \(giver).")
    }
    if let site = quest.whereabouts {
      facts.append("At \(site.place).")
      if let far = save.distance(
        to: site.place
      ), far > 0 {
        facts.append("\(far) min on foot.")
      }
    }
    if let span = quest.hours {
      facts.append(hours(span))
    }
    return facts.joined(separator: " ")
  }

  /// What the app gives to tell now.
  private static func line(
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
