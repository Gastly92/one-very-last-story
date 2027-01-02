import Foundation

/// What the narrator is told about harm:
/// the layers, the blow a turn ends on and
/// harm that lasts, and their tools'
/// schemas, as the Responses API takes
/// them.
extension ChatGPT {
  /// Layers, blows and lasting harm, within
  /// `instructions`.
  static let harm = """
    The character has no health number, \
    only layers: what keeps them in the \
    fight, outermost first (armor, a \
    ward, a flak vest, a pressure suit, \
    a thick winter coat, a good name, \
    and last their own grit or nerve). \
    `heal` mends the innermost out; give \
    `layer` only when the story sends it \
    to one layer (a smith mending the \
    mail, a medic patching the suit, a \
    night's sleep for their nerve). \
    `shield` adds a layer the story gives \
    (or makes one larger) and `shed` \
    loses one for good, never the last \
    one: add another first. A layer at 0 \
    is broken until mended.

    You never say how much harm is done: \
    dice do. Anything can hurt the \
    character (a blade, a bullet, a fall, \
    a rock slide, a scandal), and what \
    does ends the turn. Tell it up to the \
    moment it lands, not how badly it \
    hurts or what stops it, and call \
    `finish` with `blows`, one for each \
    person hurt: what's \
    coming, in a few words ("an arrow \
    from the dark", "the drop to the \
    street"), and the size of its damage \
    die, from 4 for a punch or a bad \
    stumble, 6 or 8 for a weapon, 10 or \
    12 for what could kill an ordinary \
    person, to 20 for a disaster. More \
    foes or a worse place make it larger; \
    how well the player plays doesn't, as \
    the app counts that. Set `deadly` \
    to yes only for what no die fits and \
    nobody lives through by luck, like a \
    jump from 20 stories. The app rolls the \
    blow against a defense and shows what \
    was left: pick it up from there next \
    turn. Give `play` with the blows too, \
    if nothing was rolled this turn. A \
    failed roll that would hurt someone \
    ends the turn on a blow in the same \
    way.

    Show danger before it lands, a turn \
    ahead, wherever the character could \
    see it coming (the guard draws a \
    sword, the ice creaks), and let the \
    player answer it. Only a true \
    surprise lands at once. Most turns \
    end with no blow.

    Harm that lasts, like freezing, a \
    poison, a fever or a slow leak in a \
    suit, is `afflict`, never a blow each \
    turn: a `condition` with its name in \
    the story's words, a small die, how \
    many minutes between its rolls (5 in \
    a blizzard, 60 for a slow poison) and \
    what would end it, as the character \
    knows it. Warn of it a turn ahead \
    (their fingers go numb). The app \
    rolls it as time passes, past the \
    outer layers to the innermost. \
    `relieve` it as soon as the story \
    ends it: shelter and a fire, the \
    antidote, a patch.

    With nothing left in any layer, a \
    judge rules whether the character \
    lives. Never tell their death \
    yourself unless you're told of such a \
    ruling. Being beaten, captured or \
    left behind is yours to tell.
    """

  /// Each lasting harm, with what would end
  /// it.
  static func lasting(
    _ conditions: [Condition]
  ) -> String {
    conditions.map {
      "\($0.name) (d\($0.die) every "
        + "\($0.every) minutes, until: "
        + "\($0.ends))"
    }
    .joined(separator: "; ")
  }

  /// A lasting harm's schema
  /// (`ToolCondition`).
  static let condition = """
    {"type": "object", "properties": {
    "name": {"type": "string",
    "description": "in the story's words, \
    short."},
    "die": {"type": "integer",
    "enum": [4, 6, 8, 10, 12, 20],
    "description": "its damage die's \
    sides."},
    "every": {"type": "integer",
    "minimum": 1, "description": "the \
    minutes between rolls."},
    "ends": {"type": "string",
    "description": "what would end it, in \
    a few words."}},
    "required": ["name"]}
    """

  /// A blow's schema (`ToolBlow`).
  static let blow = """
    {"type": "object",
    "properties": {
    "who": {"type": "string",
    "description": "whom it hits, by the \
    name on their sheet. Leave out for \
    the character."},
    "what": {"type": "string",
    "description": "what's coming, in a \
    few words, in the player's language."},
    "die": {"type": "integer",
    "enum": [4, 6, 8, 10, 12, 20],
    "description": "its damage die's \
    sides."},
    "deadly": {"type": "string",
    "enum": ["no", "yes"],
    "description": "yes only for what no \
    die fits, or for a foe the player's \
    plan left no defense. Give the die it \
    would roll all the same."},
    "mortal": {"type": "string",
    "enum": ["no", "yes"],
    "description": "for a foe: yes if they \
    would be dead should it leave them \
    nothing, and the character could tell. \
    No for someone knocked down, or whose \
    death they couldn't be sure of."}},
    "required": ["what", "die"]}
    """

  /// What the narrator is asked once the
  /// judge ruled on the character's life:
  /// how the turn ends.
  static func aftermath(
    _ toll: Toll,
    _ fate: Fate,
    gust: String = ""
  ) -> String {
    let dice = toll.hits.map(\.summary)
      .joined(separator: "; ")
    let ruling = fate.isDead
      ? """
      they die\(hope(fate.way)). Tell \
      their end as it deserves, in a \
      paragraph or two, but not what comes \
      after: the player decides if the \
      story goes on, and as whom. Call \
      `finish` with no suggestions and \
      their name as `fallen`.
      """
      : """
      they live, barely. Tell how, in a \
      paragraph or two (beaten, captured, \
      left for dead, dragged clear, as the \
      story decides), with what stays with \
      them, and call `finish` with what \
      they could do next.
      """
    return """
      The turn's harm: \(dice)
      It left the character with nothing. \
      The judge ruled: \(ruling)
      The judge's reason: \(fate.reason)
      \(blown(gust))
      Carry on right after your own words. \
      No more rolls, changes or blows.
      """
  }
}

extension ChatGPT {
  /// What the narrator hears of the Joker's
  /// `gust`; empty with none.
  private static func blown(
    _ gust: String
  ) -> String {
    gust.isEmpty ? "" : """
      Just before, this happened, so tell \
      it: \(gust)
      """
  }

  /// What the narrator hears of a way back
  /// the judge allowed.
  private static func hope(
    _ way: Way?
  ) -> String {
    way.map {
      """
      , but not beyond reach: \(terms($0)). \
      Let the story hint at it, without \
      starting on it
      """
    } ?? ""
  }

  /// A request for one tool call, from
  /// someone told `rules` and shown
  /// `prompt`, with `tools` of their own.
  static func consulting(
    _ rules: String,
    _ prompt: String,
    tools: String,
    model: String,
    token: String
  ) throws -> URLRequest {
    let functions = try JSONSerialization
      .jsonObject(with: Data(tools.utf8))
    let story: [String: Any] = [
      "type": "namespace",
      "name": namespace,
      "description": "your answer.",
      "tools": functions,
    ]
    let message = [
      "role": "user", "content": prompt,
    ]
    let body: [String: Any] = [
      "model": model,
      "instructions": rules,
      "input": [message],
      "tools": [story],
      "store": false,
      "stream": true,
    ]
    return try request(
      "responses",
      token: token,
      body: try JSONSerialization.data(
        withJSONObject: body
      )
    )
  }
}
