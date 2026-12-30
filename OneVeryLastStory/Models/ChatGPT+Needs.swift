/// What the models are told about time: the
/// character's needs, how pools come back
/// and the story's clock, and their tools'
/// schemas, as the Responses API takes
/// them.
extension ChatGPT {
  /// Needs and the clock, within
  /// `instructions`.
  static let needing = """
    Time tells on the character. Their \
    needs are on the sheet: hunger and \
    sleep for most people, a battery for \
    an android, blood for a vampire, none \
    for some. The \
    app wears them down as the story's \
    time passes; you never do. Each is \
    fine, low or critical, with the \
    story's word for it. Leave a fine one \
    alone. Let a low one show now and \
    then, in a small way (a yawn, a \
    grumbling stomach, a dimming \
    display), and offer a way to meet it \
    where the scene has one: a diner \
    across the street, a cot in the back \
    room. A critical one presses: it does \
    harm as time passes, and can kill. \
    Never name a stage or a number.

    When the character eats, sleeps or \
    the like, `restore` the need (its name \
    as the `pool`) with `amount` from 1 to \
    \(Need.whole), how far this meets it: \
    1 a crumb, 5 a scrap of bread or a \
    doze, \(Need.whole) a whole meal or a \
    full night's sleep. `use` the food in \
    the same `change`. What a need weighs \
    on suffers while it's low; the app \
    counts that, so don't lower skills or \
    pools for it. `need` changes a need \
    the story has changed, or its words \
    (leave out what stays), or adds one \
    the story gives, like a curse's \
    thirst.

    The clock on the sheet is the app's \
    sum of the time your turns took. Keep \
    to it, within an hour or so, for \
    light, meals and who's awake; where \
    your own words said otherwise, go by \
    the story.
    """

  /// The clock, the needs and how each
  /// stands, as lines of a sheet.
  static func upkeep(
    _ upkeep: Upkeep
  ) -> String {
    let needs = upkeep.needs.map { need in
      let loads = need.weighs
        .joined(separator: ", ")
      let weight = loads.isEmpty
        ? "" : ", weighs on \(loads)"
      return """
        \(need.name): \(need.stage.title) \
        ("\(need.word)")\(weight)
        """
    }
    return """
      Needs: \(needs.joined(separator: "; "))
      The clock: \(time(upkeep.clock))
      """
  }

  /// `clock` as "day 2, 14:05".
  static func time(_ clock: Int) -> String {
    let day = clock / Upkeep.day + 1
    let hour = clock % Upkeep.day / 60
    let rest = clock % 60
    let minute = rest < 10
      ? "0\(rest)" : "\(rest)"
    return "day \(day), \(hour):\(minute)"
  }

  /// `pools`, with what's left of each and
  /// how it comes back.
  static func pools(
    _ pools: [Pool]
  ) -> String {
    pools.map { pool in
      let left = "\(pool.name) "
        + "\(pool.now)/\(pool.full)"
      return pool.refill.map {
        "\(left) (comes back: \($0.how)"
          + ($0.isKept ? ", by itself" : "")
          + ")"
      } ?? left
    }
    .joined(separator: ", ")
  }

  /// What the narrator is asked after a turn
  /// that took a season or more: to look at
  /// the skills again.
  static func faded(
    _ minutes: Int?
  ) -> String {
    guard let minutes else {
      return ""
    }
    let months = minutes
      / (30 * Upkeep.day)
    let time = months < 24
      ? "\(months) months"
      : "\(months / 12) years"
    return """

      About \(time) went by in the last \
      turn. Look at the skills again, the \
      companions' too: with this turn, \
      `rate` down the few that went unused, \
      and up what filled that time, and \
      let it show in the telling.
      """
  }

  /// What the reviewer is told about needs
  /// and pools, within `reviewing`.
  static let restoring = """
    If the character ate, slept or \
    otherwise met one of the needs listed, \
    report `restore` with its name as the \
    `pool` and, as `amount`, how far it \
    met it, from 1 to \(Need.whole): 1 a \
    crumb, 5 a scrap of bread or a doze, \
    \(Need.whole) a whole meal or a full \
    night. If something refilled one of \
    the pools listed (a potion, a shrine, \
    a breather), report `restore` with \
    its name and about how much. One that \
    comes back by itself, the app refills: \
    report that only if something else in \
    the turn refilled it too, like a \
    potion before bed, never for the \
    sleep or the sunrise. Never report a \
    need or a pool that isn't listed.
    """

  /// A need's schema (`Want`).
  static let need = """
    {"type": "object", "properties": {
    "name": {"type": "string",
    "description": "what they need, one or \
    two words: Hunger, Sleep, Charge."},
    "lasts": {"type": "integer",
    "minimum": 60, "description": "the \
    minutes from fully met until it's \
    low; it's critical at three times \
    that. 480 for an ordinary person's \
    hunger, 960 for sleep."},
    "fine": {"type": "string",
    "description": "the word the player \
    sees while it's met: Well fed."},
    "low": {"type": "string",
    "description": "while it's low: \
    Peckish."},
    "critical": {"type": "string",
    "description": "once it's critical: \
    Starving."},
    "weighs": {"type": "array",
    "maxItems": \(Need.loads),
    "items": {"type": "string"},
    "description": "the pools and skills, \
    by name, that suffer while it's \
    low."}},
    "required": ["name"]}
    """

  /// A pool's way back's schema
  /// (`Refill`).
  static let refill = """
    {"type": "object", "properties": {
    "how": {"type": "string",
    "description": "how the pool comes \
    back, in a few words the player \
    sees: with sleep, at sunrise, at a \
    shrine to the Moon."},
    "need": {"type": "string",
    "description": "if meeting a need \
    refills it (sleep), that need's \
    name."},
    "every": {"type": "integer",
    "minimum": 0, "description": "if the \
    clock refills it, the minutes between \
    refills: 1440 for each sunrise. \
    Otherwise 0."},
    "first": {"type": "integer",
    "minimum": 0, "description": "with \
    every: when the first comes, in \
    minutes after the midnight before the \
    story starts. 360 for six in the \
    morning."}},
    "required": ["how"]}
    """

  /// Needs, how pools come back and the
  /// time, within the writer's `opening`.
  static let waning = """
    Give what the character must see to \
    as time passes, as `needs`: hunger \
    and sleep for most people, but what \
    fits who they are (an android's \
    charge, a diver's air between tanks, \
    no sleep for an elf, more meals for a \
    giant). For each, how many minutes it \
    `lasts` until it's low, a word for \
    each stage in the story's own voice, \
    and which of their pools or skills it \
    `weighs` on (hunger on a runner's \
    stamina, no sleep on a surgeon's \
    steady hands). For each pool, give \
    `refill`, how it comes back, each in \
    its own way: many with a need, like \
    sleep; some by the clock; some only \
    at a place or by doing something. \
    Set `time` to the time of day the \
    story starts, in minutes since \
    midnight.
    """
}

extension Refill {
  /// Whether the app sees to it by itself.
  var isKept: Bool {
    need != nil || every != nil
  }
}
