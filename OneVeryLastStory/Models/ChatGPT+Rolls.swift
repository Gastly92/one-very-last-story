/// What the narrator is told about rolls
/// and strengths, and the `roll` tool as
/// the Responses API takes it.
extension ChatGPT {
  /// Rolls for one or several, and the
  /// narrator's view of the play, within
  /// `instructions`.
  static let rolling = """
    One `roll` settles one thing for \
    everyone who tries it at the same \
    time. List in `tries` each person who \
    could fail by themselves: the \
    character (no `who`), companions, and \
    anyone else there, by the names on \
    their sheets. Four people jump a gap: \
    four tries, so one can trip while the \
    rest land. List each person once; a \
    crowd rolls once, as one. `target` is \
    how hard the thing itself is, the \
    same for all of them. Don't make it \
    easier or harder for who tries it or \
    how well the player plays: the app adds \
    those (being encumbered still makes it \
    harder). For each, name in `strength` \
    the one skill on their own sheet that \
    matters most here, or the weakness \
    that gets in the way, and the app adds \
    its number; leave it out if none fits. \
    Tell what happens to each as their own \
    line under Rolls says.

    When something is shot or thrown, put \
    it in `cost` and say in `shot` what it \
    is, who or what it's aimed at and where \
    a miss would end up. The app rolls for \
    whether it's still whole and puts it \
    there: on the one it hit, or in that \
    spot. Don't add it yourself. The \
    character can take it back like \
    anything else there. What's listed as \
    broken is gone.

    `play` is your view of how the player \
    plays this turn, from -5 to 5, and \
    the app adds it to every die of the \
    turn, to the defense of the character \
    and those with them against a blow, \
    and to the harm their foes take (as \
    "your play"). \
    Settle it \
    before any die is rolled; the turn's \
    first one holds. Judge the idea, not \
    its length. 0 is a plain "I dodge" or \
    "I ask them". Above 0 is an idea that \
    would work here: using the place, \
    something carried, a skill or \
    someone's weakness in a way that \
    fits. One short sentence can earn 5. \
    Below 0 is careless or clumsy. Fine \
    words, saying that it works, and \
    things the character doesn't have \
    earn nothing, and the same trick \
    again earns less.
    """

  /// Skills' numbers, and companions'
  /// skills, within `instructions`.
  static let strengths = """
    A skill can have a number, its \
    strength (`bonus`), from -5 to 10: 2 \
    is trained, 5 an expert, 10 a legend, \
    and below 0 a weakness (heavy, a bad \
    knee, no head for figures). `rate` a \
    skill to set a new number. Up is \
    rare, a point or two at a time, when \
    the story earns it: practice, a \
    teacher, a hard lesson. A weakness can \
    be worked on like that too: when the \
    player has the character keep at it, \
    over days and not in one try, `rate` \
    it up a point, and once it's 0 or \
    more, `learn` it again with a note of \
    what it is now. Down is an \
    injury, a curse or the like. A skill \
    that's faded stays on the sheet, low, \
    with a note of what it was (`learn` \
    it again under its name to change the \
    note, which keeps its number), and \
    comes back faster than it was first \
    learned. When a season or more has \
    gone by, you're told to look at them \
    again. Numbers rise and fall with \
    the story, not with levels.

    Everyone else with a sheet has skills \
    of their own, up to \(Trait.few) each \
    and with no pools. The Keeper gives \
    them; add one with `learn` only when \
    the story shows something it can't \
    have known. `rate` and `forget` take \
    `who` for theirs too.
    """

  /// What `companions` can do: each skill
  /// after whose it is, the newest that
  /// fit.
  static func gifts(
    _ companions: [Companion]
  ) -> String {
    let lines = companions.flatMap { one in
      one.traits.map {
        "\(one.name), " + listed($0)
      }
    }
    return fitting(lines, in: skillShare)
      .joined(separator: "; ")
  }

  /// What the character can do, and what
  /// everyone else there can, as lines of a
  /// sheet.
  static func skills(
    _ save: Save
  ) -> String {
    """
    \(powers(save))
    Companions' skills: \
    \(gifts(save.party))
    Others' skills: \(gifts(save.here))
    """
  }

  /// The `roll` tool.
  static let rollTool = """
    {"type": "function", "name": "roll",
    "description": "roll a d20 for each \
    person who tries an action that could \
    fail. Cost is what the action takes \
    whatever the rolls.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "target": {"type": "integer",
    "minimum": 2, "maximum": 20,
    "description": "how hard the thing \
    itself is, the same for everyone."},
    "tries": {"type": "array",
    "minItems": 1,
    "maxItems": \(Request.most),
    "description": "each person who tries \
    it, once.",
    "items": {"type": "object",
    "properties": {
    "who": {"type": "string",
    "description": "their name. Leave out \
    for the character."},
    "label": {"type": "string",
    "description": "what they attempt, in \
    the player's language."},
    "strength": {"type": "string",
    "description": "the one skill on \
    their sheet it leans on, by its name \
    there. Leave out if none fits."}},
    "required": ["label"]}},
    "play": {"type": "integer",
    "minimum": -5, "maximum": 5,
    "description": "your view of how the \
    player plays this turn: 0 is plain."},
    "cost": {"type": "array",
    "items": \(change)},
    "shot": {"type": "object",
    "description": "only when something in \
    cost is shot or thrown and could be \
    picked up again (an arrow, a knife, a \
    stone). Leave out for bullets and the \
    like.",
    "properties": {
    "item": {"type": "string",
    "description": "the item, by its name \
    in cost."},
    "target": {"type": "string",
    "description": "who it's aimed at, by \
    the name on their sheet, or the spot."},
    "past": {"type": "string",
    "description": "where a miss ends up: \
    a spot of the place, or the place."},
    "sturdy": {"type": "string",
    "enum": ["no", "yes"],
    "description": "yes for what doesn't \
    break (a knife, a stone)."}},
    "required": ["item"]}},
    "required": ["action", "target",
    "tries", "play"]}}
    """
}
