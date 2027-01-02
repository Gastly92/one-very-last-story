/// What people have on them that can't be
/// seen: what each model is told of it, and
/// the `search` tool.
extension ChatGPT {
  /// Searching and stealing, within
  /// `instructions`.
  static let searching = """
    What's on someone's sheet is what can \
    be seen on them, or was found. People \
    may have more on them; you aren't told \
    what, or whether they do, so never \
    hint at it. When the character, or \
    someone with them, goes through what \
    someone has on them (a body, a \
    prisoner, a sleeper's coat, a pocket \
    in a crowd), call `search` before you \
    tell what comes of it. Name in `of` \
    whose things they are, and the app \
    looks and rolls. Give `target`, how \
    hard it is to do unnoticed, only if \
    they could notice and would mind; if \
    that fails they're caught at it, and \
    find nothing. For a crowd, `amount` is \
    how many of them are searched: only \
    one may have the thing. Its line under \
    Rolls is all anyone knows. What was \
    found is on their sheet now: to take \
    it, `use` it from them and `add` it to \
    whoever takes it, in one `change`. \
    "Nothing found" means they didn't find \
    anything, not that there's nothing: \
    tell it so. You may fill in ordinary \
    things of no use (lint, a crust, a \
    ticket stub), but anything that would \
    matter, like a key, a weapon, a letter \
    or real money, comes only from the \
    sheet or a `search`.

    For what can be seen on someone, \
    don't `search`: to take it from \
    someone who'd mind, `roll`, then move \
    it. Others steal too: `roll` for them, \
    and move what they take from the \
    character's things to theirs.
    """

  /// What the Keeper's check is told, within
  /// `reviewing`.
  static let hushing = """
    What others have on them is listed, \
    and what the spots of a place hold, \
    with what a search this turn found. \
    Under Hidden is what no one in the \
    story has found; only you see it. If \
    the turn has someone find, take, see \
    or be told of a thing of that kind on \
    a person, or in a spot, that isn't \
    listed with it, it \
    isn't so: leave it out of the changes, \
    and let `evidence` say only that it \
    wasn't found. Ordinary things of no \
    use may be made up. Never name what's \
    under Hidden, or say that anything is \
    hidden, in `evidence`, in `way` or in \
    a question: others read those.
    """

  /// What the Keeper is told when it makes
  /// sheets, within `makingRules`.
  static let concealing = """
    Mark what can't be seen on them with \
    `hidden`: how hard it is to find for \
    someone who goes through their things, \
    from 2 to 25. A plain pocket is 5, an \
    inner pocket or a boot 10, sewn into a \
    hem 15, where no one would think to \
    look 20. Money is an item of its own, \
    named for what it is, with how many as \
    its `count`: never part of a purse's \
    name. Say where in `place`. The \
    storyteller sees only what isn't \
    marked, so mark all that a stranger \
    wouldn't see: what's in pockets, and \
    whatever they'd rather no one knew \
    they had. Most people have a thing or \
    two like that, and most of those \
    matter to no one else. In a crowd, set \
    `one` for what only one of them has, \
    like the key to the gate. Don't make \
    it easy or hard for the player: put it \
    where that person would.
    """

  /// What `people` hide, for the Keeper's
  /// and the judge's eyes: the newest that
  /// fit.
  static func hidden(
    _ people: [Companion]
  ) -> String {
    let lines = people.flatMap { one in
      one.secrets.map {
        "\(one.name): \(items([$0.stack]))"
      }
    }
    return lines.isEmpty ? "none"
      : fitting(lines, in: sheetShare)
      .joined(separator: "; ")
  }

  /// The `search` tool.
  static let searchTool = """
    {"type": "function", "name": "search",
    "description": "have the character or \
    someone with them go through what \
    someone has on them. The app says \
    what they find. The same for a spot of \
    the place they're in.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "of": {"type": "string",
    "description": "whose things they \
    are, by the name on their sheet. \
    Leave out for a spot."},
    "spot": {"type": "string",
    "description": "the spot searched, by \
    its name if it's listed; \
    \(Frisk.around) for a careful look \
    round the whole place."},
    "label": {"type": "string",
    "description": "what's attempted, in \
    the player's language."},
    "who": {"type": "string",
    "description": "who searches. Leave \
    out for the character."},
    "strength": {"type": "string",
    "description": "the one skill on \
    their sheet it leans on, by its name \
    there. Leave out if none fits."},
    "target": {"type": "integer",
    "minimum": 2, "maximum": 20,
    "description": "how hard it is to do \
    unnoticed. Leave out if no one could \
    notice or mind."},
    "amount": {"type": "integer",
    "minimum": 1,
    "description": "for a crowd: how many \
    of them are searched."},
    "play": {"type": "integer",
    "minimum": -5, "maximum": 5,
    "description": "your view of how the \
    player plays this turn: 0 is plain."}},
    "required": ["action", "label",
    "play"]}}
    """
}
