/// The place at hand: what the narrator and
/// the Keeper's check are told of it, and
/// the `travel` tool.
extension ChatGPT {
  /// Places, within `instructions`.
  static let roaming = """
    The place the character is in is \
    listed as Place, with what anyone \
    there would see: its spots, what's in \
    the way of them as layers, what lies \
    in plain sight on them, and the ways \
    on. Show it as they'd see it, a bit at \
    a time, small signs too, in passing \
    and without saying what they mean. \
    When they look for something, open \
    something or go through a spot, call \
    `search` with `spot`, and tell only \
    what its line under Rolls says. A \
    careful look round all of it, a scan \
    or a trained eye on it is a `search` \
    of `\(Frisk.around)`, and it pays: it \
    can show a sign, or a trap. If \
    something is in the way of a spot, \
    get past it first: `roll` if that \
    could fail, then `shed` that layer \
    with the spot as `who`. To take \
    something from a spot, `use` it from \
    the spot (`who`) and `add` it to \
    whoever takes it, in one `change`, \
    one spot in each; to leave it there, \
    the other way round, `use` from who has \
    it and `add` to the spot in the same \
    `change`. With no spot \
    that fits, the place's own name will do \
    as `who`. A place or a spot is never \
    someone: don't `join` or `enter` it. \
    What the character left somewhere \
    stays there, safe, until someone goes \
    there and takes it; Left elsewhere \
    lists what's in other places. \
    Under Set off are traps that went off \
    this turn: the app has each hurt \
    someone when the turn ends, so end it \
    there, and give no blow for it.

    Where nothing is listed, fill in \
    ordinary things (string in a drawer, \
    dust behind a tapestry), never what \
    would matter. Once you've told it, \
    it's true: note what's worth it with \
    `spot` (the spot as `who`, what's so \
    as `note`), and what changed for good \
    too, like a door left broken.

    When the character leaves for \
    somewhere else, call `travel` before \
    you tell what's there: `to` is the way \
    on as it's listed, a place they know, \
    or where they're headed if no way \
    listed \
    leads there. The minutes beside a way \
    are on foot; if they ride, drive or \
    fly, give `pace`, how many times \
    faster that is. The app counts the \
    time, so never tell a way shorter than \
    it is. The place comes back as \
    Place, with who's there; tell their \
    arrival by it. Those with them come \
    along, and everyone else stays. Don't \
    say what's behind a way they haven't \
    taken beyond how it looks from here. \
    With no place listed, the story tells \
    where they are.
    """

  /// What the Keeper's check is told, within
  /// `reviewing`.
  static let placing = """
    If the turn as told leaves the \
    character somewhere other than the \
    place given, name it in `place` (a \
    few words, as the story does). Moving \
    about within it isn't leaving.
    """

  /// The place at hand, as a line of the
  /// character's sheet.
  static func place(
    _ world: World
  ) -> String {
    guard let here = world.here else {
      return """
        Place: \
        \(world.lead ?? "not made yet")
        """
    }
    let ways = here.exits.map {
      way($0, in: world)
    }
    return """
      Place: \(here.name). \(here.look)
      Its spots: \(party(here.spots))
      Ways on: \
      \(ways.joined(separator: "; "))
      """
  }

  /// What the character left in places other
  /// than the one at hand.
  static func stored(
    _ save: Save
  ) -> String {
    let lines = save.shelves
      .filter {
        $0.place.folded != save.world.spot
      }
      .map {
        """
        \($0.stack.item) ×\($0.stack.count) \
        (\($0.place), \($0.spot))
        """
      }
    let all = fitting(
      lines, in: sheetShare
    )
    .joined(separator: "; ")
    return """
      Left elsewhere: \
      \(all.isEmpty ? "nothing" : all)
      """
  }

  /// One way on, with what's behind it only
  /// if they've been there.
  private static func way(
    _ exit: Exit,
    in world: World
  ) -> String {
    var facts: [String] = []
    if let goal = exit.goal,
      world.knows(goal),
      goal.folded != exit.sign.folded {
      facts.append("to \(goal)")
    }
    if exit.minutes > 0 {
      facts.append("\(exit.minutes) min")
    }
    return facts.isEmpty ? exit.sign
      : exit.sign + " ("
      + facts.joined(separator: ", ") + ")"
  }

  /// The traps that went off, and whom they
  /// hit.
  static func trapped(
    _ sprung: [Blow]
  ) -> String {
    let lines = sprung.map {
      let who = $0.who ?? "the character"
      return "\($0.what), on \(who)"
    }
    let all = lines.joined(separator: "; ")
    return """
      Set off: \(all)
      """
  }

  /// The `travel` tool.
  static let travelTool = """
    {"type": "function", "name": "travel",
    "description": "take the character, \
    and those with them, to another \
    place.",
    "parameters": {"type": "object",
    "properties": {
    "action": {"type": "string",
    "description": "a short id, unique \
    this turn."},
    "to": {"type": "string",
    "description": "the way on, as it's \
    listed; or the name of a place."},
    "pace": {"type": "integer",
    "minimum": 1,
    "description": "how many times faster \
    than on foot they go: 1 on foot, 2 on \
    horseback, 3 by bicycle, 12 by car. \
    Leave out on foot."}},
    "required": ["action", "to"]}}
    """
}
