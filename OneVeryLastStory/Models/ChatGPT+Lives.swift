import Foundation

/// What the models are told about death and
/// after (since 0.12.0): whom the player
/// plays, the way back being tried, and how
/// the Keeper names one.
extension ChatGPT {
  /// `way` in short: how, what it takes,
  /// how long there is and what it leaves.
  static func terms(_ way: Way) -> String {
    let things = way.things.isEmpty
      ? "nothing" : items(way.things)
    let who = way.isWalked
      ? "they walk it themselves"
      : "someone who was with them does it"
    return """
      \(way.how) (\(who); it takes: \
      \(things); within \(way.minutes) \
      minutes; it leaves: \(way.mark))
      """
  }

  /// Whom the player plays now and who died
  /// before, as lines of a prompt; empty
  /// until someone does.
  static func passing(
    _ lives: Lives,
    at clock: Int
  ) -> String {
    guard let name = lives.name else {
      return ""
    }
    let dead = lives.fallen.filter {
      $0.stage != .back
    }
    let now = "The character is \(name) now."
    return (["", now] + dead.map {
      buried($0, at: clock)
    })
    .joined(separator: "\n")
  }

  /// How `one` died, and what others were
  /// to them.
  private static func buried(
    _ one: Fallen,
    at clock: Int
  ) -> String {
    let bonds = one.bonds
      .sorted { $0.key < $1.key }
      .map { "\($0.key): \($0.value)" }
      .joined(separator: ", ")
    var said = [
      "\(one.name) died: \(one.how)",
    ]
    if !bonds.isEmpty {
      said.append(
        "What others were to them: \(bonds)."
      )
    }
    if let open = seeking(one, at: clock) {
      said.append(open)
    }
    return said.joined(separator: " ")
  }

  /// The way back for `one`, if it's being
  /// tried.
  private static func seeking(
    _ one: Fallen,
    at clock: Int
  ) -> String? {
    guard one.isSought, let open = one.way,
      let due = one.due
    else { return nil }
    let left = max(0, due - clock)
    let dead = one.stage == .walking
      ? " Until then the character is dead, "
        + "and nothing living needs them."
      : ""
    return """
      The way back for \(one.name): \
      \(terms(open)). Minutes left: \
      \(left).\(dead)
      """
  }

  /// What the narrator is told of someone
  /// new to play, the turn it starts with.
  static func handover(
    _ save: Save,
    _ message: String
  ) -> String {
    guard let name = save.lives.name,
      save.lives.opening == message
    else { return "" }
    return """

      The player's character just died, and \
      the player goes on as \(name). \
      "You" is \(name) from here on. Open \
      from where \(name) is now, with \
      what's on their sheet, what they knew \
      and what they want; earlier turns \
      told someone else's side. Don't tell \
      what \(name) couldn't know, and give \
      the journal's `bond` anew for those \
      who matter to them.
      """
  }

  /// Bringing someone back, within
  /// `instructions`.
  static let returning = """
    The dead stay dead, with one \
    exception: if the prompt lists a way \
    back for someone, play it out as \
    hard and as strange as it sounds, \
    and never hand it over. Once the \
    story has done it, all of it, and \
    what it takes is on the character's \
    own sheet, call `change` with \
    `revive` and `who`, and tell their \
    return. The app uses up what it takes \
    (never `use` it too), puts what it \
    leaves on their sheet and hands the \
    player back to them once the turn \
    ends. When the minutes run out, it's \
    over: let the player feel the time \
    pass. Nothing else brings anyone the \
    player had back.
    """

  /// What the Keeper is told of ways back,
  /// within `reviewing`.
  static let reaching = """
    If the turn says it could kill the \
    character, say in `way` whether this \
    world has a way back from death that \
    fits everything told so far: a spell \
    whose parts must be gathered, a \
    ferryman who bargains for souls, a \
    workshop that can rebuild an \
    android, a surgeon with a cold room. \
    Most don't: leave `way` out unless \
    the story truly has room for it, and \
    don't be kind. Make it hard, and give \
    it a price: things to find or win \
    (named short, as the sheet would), \
    how long there is, and what it leaves \
    for good, which may be dark where the \
    world is (an oath broken, a debt to \
    something that collects). You don't \
    decide if they die, and you're not \
    told. Report `revive` with `who` when \
    the turn told that someone listed as \
    looked for was brought back by the \
    way given, and not what that took.
    """

  /// A way back's schema (`ToolWay`).
  static let way = """
    {"type": "object",
    "description": "only if the turn \
    could kill the character and this \
    world has one: the way back.",
    "properties": {
    "how": {"type": "string",
    "description": "what must be done, in \
    a sentence, in the player's \
    language."},
    "takes": {"type": "array",
    "maxItems": \(Way.most),
    "description": "the things it uses \
    up, if any.",
    "items": {"type": "object",
    "properties": {
    "item": {"type": "string"},
    "count": {"type": "integer",
    "minimum": 1}},
    "required": ["item"]}},
    "minutes": {"type": "integer",
    "minimum": \(Need.spans.lowerBound),
    "description": "how long there is: \
    4320 for three days."},
    "who": {"type": "string",
    "enum": ["companion", "fallen"],
    "description": "who does it: someone \
    who was with them, or the fallen \
    themselves, where the way leads \
    through a land of the dead or the \
    like."},
    "leaves": {"type": "string",
    "description": "what stays with them \
    for good, in a few words, in the \
    player's language: a heart that \
    skips."},
    "weakens": {"type": "string",
    "description": "the skill or layer of \
    theirs it weakens for good, by its \
    name on the sheet."}},
    "required": ["how", "minutes", "who",
    "leaves"]}
    """
}

/// A way back as the Keeper gives it
/// (`report`).
struct ToolWay: Decodable {
  struct Thing: Decodable {
    let item: String
    var count: Int?
  }

  var how: String?
  var takes: [Thing]?
  var minutes: Int?
  var who: String?
  var leaves: String?
  var weakens: String?

  /// The way, if it's one: a model may send
  /// it blank for none.
  var way: Way? {
    Way(
      how: how ?? "",
      things: (takes ?? []).map {
        Stack(
          item: $0.item, count: $0.count ?? 1
        )
      },
      minutes: minutes ?? 0,
      mark: leaves ?? "",
      weakens: weakens ?? "",
      isWalked: who == "fallen"
    )
    .kept
  }
}
