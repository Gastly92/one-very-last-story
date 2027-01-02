/// Everyone but the character: how prompts
/// list their sheets, what the narrator is
/// told about fights, and how others meet a
/// blow.
extension ChatGPT {
  /// The most characters of others' sheets
  /// sent with a request.
  static let sheetShare = 4000

  /// `people`, each with how many they are,
  /// who they are, what they carry and
  /// their layers: the newest that fit.
  static func party(
    _ people: [Companion]
  ) -> String {
    fitting(
      people.map(listed), in: sheetShare
    )
    .joined(separator: "; ")
  }

  /// One sheet, e.g. "Guards (3 of 4
  /// standing; tired): halberd ×4 (layers
  /// Mail 6 of 8)".
  private static func listed(
    _ one: Companion
  ) -> String {
    var facts: [String] = []
    if one.count > 1 {
      facts.append(
        "\(one.standing) of \(one.count) "
          + "standing"
      )
    }
    if !one.note.isEmpty {
      facts.append(one.note)
    }
    let who = facts.isEmpty ? "" : " ("
      + facts.joined(separator: "; ") + ")"
    let worn = one.isMade
      ? " (layers \(layers(one.layers)))"
      : ""
    return "\(one.name)\(who): "
      + items(one.items) + worn
  }

  /// The names of those of `people` who
  /// left.
  static func gone(
    _ people: [Companion]
  ) -> String {
    people.filter(\.isAway)
      .map(\.name)
      .joined(separator: ", ")
  }

  /// Those a blow is coming at, with what
  /// they have against it.
  static func targets(
    _ targets: [Target]
  ) -> String {
    guard !targets.isEmpty else {
      return "none"
    }
    return targets.map {
      let end = $0.isFinal
        ? " (meant to end them outright)"
        : ""
      let worn = layers($0.layers)
      return """

        \($0.who): \
        \($0.what)\(end). \
        Layers \(worn), items: \
        \(items($0.items)).
        """
    }
    .joined()
  }

  /// The blows `draft` ends on, and for
  /// whom.
  static func blows(
    _ draft: Ending?
  ) -> String {
    let words = (draft?.blows ?? []).map {
      $0.who.map { " for \($0)" } ?? ""
    }
    let lines = zip(
      draft?.blows ?? [], words
    )
    .map { $0.what + $1 }
    return lines.isEmpty ? "none"
      : lines.joined(separator: "; ")
  }

  /// Fights and other people's sheets,
  /// within `instructions`.
  static let fighting = """
    Companions, foes and anyone else who \
    matters have sheets like the \
    character's: layers, skills and \
    things. When someone comes into the \
    scene who may fight, be robbed, \
    traded with or tested against the \
    character, `enter` them once with \
    `who`, a `note` of who they are and, \
    for a crowd, how many (`amount`): six \
    guards, a pack of hounds or a \
    boarding party share one sheet, and \
    its layers are for all of them. Leave \
    passersby out. The Keeper makes the \
    sheet, a companion's too; until it's \
    listed, play them by their note. Then \
    go by it: they have what it says and \
    nothing else that would matter. Use \
    the name on it every time. `leave` \
    anyone who flees, parts or stays \
    behind; `enter` them again if they \
    return. Never list the player what's \
    on a sheet: show what the character \
    would see.

    A fight goes in exchanges, not turns. \
    One turn of the story is one \
    exchange: everyone acts at once, each \
    as who they are, until the player has \
    something new to decide (a few \
    seconds in a brawl, an hour in a \
    siege). The player's words cover \
    their side: what they do and what \
    they ask of companions, who may do \
    otherwise. Roll only for what could \
    fail; tell the rest. Then end the \
    exchange on its `blows`, at most one \
    for each person hurt, foes and \
    companions included, with `who`; \
    several foes on one person are one \
    blow with a larger die. A good \
    position or bad odds go into the die.

    Fights end fast. Anyone may flee, \
    yield or bargain when it goes badly, \
    and most do. Someone with nothing left \
    in any layer is out of the fight: the \
    app's line says dead or down, by what \
    the blow was marked (`mortal`), and \
    you tell how (only the character's \
    life is the judge's). When the \
    player's plan has left a foe no \
    defense at all (unseen, unhurried, \
    sure of it), \
    don't wear them down: end it with one \
    blow marked `deadly`. The same can \
    happen to the character, but only \
    after a warning they ignored.
    """

  /// What the Keeper is told of blows for
  /// others, within `reviewing`.
  static let defending = """
    Under Blows for others are people, \
    not with the character, whom the turn \
    ends on a blow for. You speak for \
    them. For each, give in `defenses` \
    how they meet it, by their name and \
    one of their own layers: "die" if it \
    takes some off (4 for a little, 6 or \
    8 for what's made for this, 10 or 12 \
    for the best there is), "through" if \
    it doesn't slow it at all, "immune" \
    if this can't hurt it. A layer at 0 \
    is broken and meets nothing. Be fair, \
    neither kind nor cruel to the player: \
    go by the layers, what they hold and \
    what the turn tells of where they \
    stand. For one meant to end them \
    outright, say "through" only if the \
    player's plan truly left them no \
    defense; otherwise answer as for any \
    blow, and a judge decides. With none \
    listed, leave `defenses` out.
    """

  /// How each of several people meets a
  /// blow (`ToolWard`), as a list's schema.
  static let wards = """
    {"type": "array",
    "description": "how each of the \
    others listed meets their blow. Leave \
    out if none.",
    "items": {"type": "object",
    "properties": {
    "who": {"type": "string",
    "description": "their name."},
    "layer": {"type": "string",
    "description": "the layer of theirs \
    that meets it."},
    "answer": {"type": "string",
    "enum": ["die", "through", "immune"]},
    "die": {"type": "integer",
    "enum": [4, 6, 8, 10, 12, 20],
    "description": "for die: the defense \
    die's sides."}},
    "required": ["who", "layer",
    "answer"]}}
    """
}
