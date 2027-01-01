/// What the narrator is told of games, and
/// the `game` tool, as the Responses API
/// takes it.
extension ChatGPT {
  /// Games, within `instructions`.
  static let gaming = """
    In a quiet hour people play: riddles, \
    a story told a line each, guessing, \
    lots, cards, darts, whatever belongs \
    to this world (knucklebones in a camp, \
    dominoes on a porch, a quiz on a long \
    flight). When the moment suits it, \
    someone may offer, or the player may; \
    never press it, and never in danger. \
    Whoever plays does it as who they \
    are: a clerk is careful, a braggart \
    bluffs, a child cheats and giggles. \
    Tell the time it takes.

    Use `game` for it. First "set" what's \
    played, with whom, and what each puts \
    in. Who plays decides what there is \
    to win. A friend usually plays for \
    the company: put in nothing, and \
    after it give them in `met` with a \
    `bond` that has grown, if it has. An \
    innkeeper may put in a few coins or a \
    meal, strangers what each of them \
    carries; or something else the story \
    suggests, or nothing but a good \
    evening. An item or money has to be \
    theirs: `amount` of an `item` on \
    their sheet. Anything else they can \
    give (a meal, a song, a secret, a \
    ride) is a `favor` in a few words, \
    never a thing or money. Say what's \
    put in out loud in the story, and \
    what the character would put in, and \
    leave it to the player: unless they \
    said they'd play for just that \
    (`agreed`), end the turn there. If \
    they don't want to, "stop" it. What's \
    set can't be changed: to play for \
    something else, "stop" it and set a \
    new one.

    If only luck decides (lots, dice, a \
    cut of cards), set `chance`: when you \
    "settle" it the app draws a number \
    for each, the highest wins, and you \
    tell it as it came. If there's \
    something to guess, settle the \
    `answer` when you set it, keep to it \
    whatever they say, and never tell it \
    before they have guessed or given up. \
    A good guess in other words is right; \
    a hint costs nothing. When the player \
    asks the riddle, `roll` for whoever \
    guesses. If skill decides (darts, arm \
    wrestling, a bluff), `roll` first. \
    Then "settle" it with the `winner`.

    The app hands over what was won when \
    it's settled, and lists it under \
    Changes: never `add` or `use` it \
    yourself. A favor won is yours to \
    tell, and to `restore` what it \
    restores. Someone who's had enough \
    stops, in their own way: those are \
    listed.
    """

  /// The game at hand in `save`, and who has
  /// had enough.
  static func games(
    _ save: Save
  ) -> String {
    let clock = save.upkeep.clock
    let done = (save.party + save.here)
      .map(\.name)
      .filter {
        save.games.isDone($0, at: clock)
      }
    let tired = done.isEmpty ? "" : """

      Had enough of games for now: \
      \(done.joined(separator: ", "))
      """
    let set = save.games.table.map {
      described(
        $0,
        isNew: $0.since == save.revision
      )
    }
    return """
      Game: \(set ?? "none")\(tired)
      """
  }

  private static func described(
    _ table: Table,
    isNew: Bool
  ) -> String {
    let stakes = table.stakes.map {
      let who = $0.who ?? "the character"
      let count = $0.count.map { " ×\($0)" }
      return "\(who): \($0.what)"
        + (count ?? "")
    }
    let names = table.others
      .joined(separator: ", ")
    var facts = [
      "\(table.game), with \(names).",
      stakes.isEmpty
        ? """
        For nothing but the evening.
        """
        : """
        Put in: \
        \(stakes.joined(separator: "; ")).
        """,
    ]
    if table.isChance {
      facts.append("The app draws.")
    }
    if let answer = table.answer {
      facts.append("""
        The answer, which the player \
        doesn't know: \(answer).
        """)
    }
    if isNew, !table.isHeard {
      facts.append("""
        Set this turn: the player hasn't \
        answered, so end the turn first.
        """)
    }
    return facts.joined(separator: " ")
  }

  /// The `game` tool.
  static let gameTool = """
    {"type": "function", "name": "game",
    "description": "set a game with \
    someone here, settle it, or stop it.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "what": {"type": "string",
    "enum": ["set", "settle", "stop"]},
    "game": {"type": "string",
    "description": "for set: what's \
    played, in a few words, in the \
    player's language."},
    "with": {"type": "array",
    "minItems": 1, "maxItems": \
    \(Table.most),
    "description": "for set: the names of \
    the others who play.",
    "items": {"type": "string"}},
    "stakes": {"type": "array",
    "description": "for set: what each \
    puts in. Leave out if nothing.",
    "items": {"type": "object",
    "properties": {
    "who": {"type": "string",
    "description": "whose it is. Leave \
    out for the character."},
    "item": {"type": "string",
    "description": "money or a thing, by \
    its name on their sheet."},
    "amount": {"type": "integer",
    "minimum": 1},
    "favor": {"type": "string",
    "description": "in place of an item: \
    something they'd do or give that no \
    sheet has."}}}},
    "chance": {"type": "boolean",
    "description": "for set: only luck \
    decides, and the app draws."},
    "answer": {"type": "string",
    "description": "for set: what there \
    is to guess. The player never sees \
    it here."},
    "agreed": {"type": "boolean",
    "description": "for set: the player \
    already said they'd play for this."},
    "winner": {"type": "string",
    "description": "for settle, unless \
    the app draws: \\"player\\", \
    \\"nobody\\" or a name."}},
    "required": ["action", "what"]}}
    """
}
