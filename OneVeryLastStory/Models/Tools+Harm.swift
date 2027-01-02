/// The blow a turn ends on, as `finish`
/// takes it.
struct ToolBlow: Codable {
  /// What `deadly` says for one no die
  /// fits.
  private static let yes = "yes"
  /// Whom a model may name the character by.
  private static let selves: Set = [
    "character", "the character", "player",
    "the player", "you", "me",
  ]

  var who: String?
  let what: String
  var die: Int?
  var deadly: String?
  var mortal: String?

  init(_ blow: Blow) {
    who = blow.who
    what = blow.what
    die = blow.die ?? blow.spare
    deadly = blow.die == nil ? Self.yes : nil
    mortal = blow.kills ? Self.yes : nil
  }

  /// The blow, with the narrator's view of
  /// the `play`; `nil` if it's blank (a
  /// model fills it in). One that says
  /// something needs a die, or to be
  /// `deadly`; then its die is spare.
  func blow(_ play: Int?) throws -> Blow? {
    let words = what.cut(to: Blow.length)
    guard !words.isEmpty else {
      return nil
    }
    let fatal = deadly == Self.yes
    let size = Dice.size(die)
    guard fatal || size != nil
    else {
      throw ToolError.invalid("blows")
    }
    let name = (who ?? "")
      .cut(to: Companion.nameLength)
    let own = name.isEmpty
      || Self.selves.contains(
        name.lowercased()
      )
    return Blow(
      what: words,
      die: fatal ? nil : size,
      play: (play ?? 0).held(to: Roll.plays),
      who: own ? nil : name,
      spare: fatal && !own ? size : nil,
      end: !own && mortal == Self.yes
        ? .death : nil
    )
  }
}

/// A lasting harm as the tools write it,
/// for `afflict` and `relieve`, and as the
/// judge leaves one.
struct ToolCondition: Codable {
  let name: String
  var die: Int?
  var every: Int?
  var ends: String?

  init(_ condition: Condition) {
    name = condition.name
    die = condition.die
    every = condition.every
    ends = condition.ends
  }

  init(ending name: String) {
    self.name = name
  }

  /// The harm, if it has a name, a die and
  /// how often it's rolled.
  var condition: Condition? {
    guard let every, every > 0 else {
      return nil
    }
    return Condition(
      name: name,
      die: die ?? 0,
      every: every,
      ends: ends ?? ""
    )
    .kept
  }
}

extension ToolEffect {
  /// Harm as a number (before 0.9.0): no
  /// one gives it, as it's rolled, for a
  /// blow or a lasting harm.
  static let harm = "hurt"

  /// The lasting harm to start.
  func afflicted() throws -> Effect {
    guard let found = condition?.condition
    else {
      throw ToolError.invalid(kind)
    }
    return .afflict(found)
  }

  /// The need to add or change.
  func needed() throws -> Effect {
    guard let need,
      !need.name.cut(to: Need.length)
        .isEmpty
    else {
      throw ToolError.invalid(kind)
    }
    return .need(need)
  }

  /// The end of a lasting harm.
  func relieved() throws -> Effect {
    let name = (condition?.name ?? "")
      .cut(to: Condition.nameLength)
    guard !name.isEmpty else {
      throw ToolError.invalid(kind)
    }
    return .relieve(name)
  }
}

extension ToolEffect {
  init(starting condition: Condition) {
    kind = "afflict"
    self.condition = ToolCondition(condition)
  }

  init(ending name: String) {
    kind = "relieve"
    condition = ToolCondition(ending: name)
  }

  init(_ item: String, _ detail: Detail) {
    kind = "describe"
    self.item = item
    note = detail.note
    weight = detail.weight
    holds = detail.holds
    zero = Zero(detail)?.rawValue
  }
}

extension [ToolEffect] {
  /// The changes read in a turn once it's
  /// told, leaving out harm: that's the
  /// dice's to say.
  func read() throws -> [Effect] {
    try filter {
      $0.kind != ToolEffect.harm
    }
    .map { try $0.effect() }
  }
}
