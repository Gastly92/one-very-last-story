import Foundation

/// A skill's number, its strength (since
/// 0.8.0): what the app adds to a roll
/// that leans on it. +2 is trained, +5 an
/// expert, +10 a legend, and below 0 a
/// weakness. It rises and falls with the
/// story (`Power.rate`).
extension Trait {
  /// The lowest and the highest: with a
  /// ceiling, no one outgrows the dice.
  static let bounds = -5...10
  /// The most a companion has.
  static let few = 6

  /// E.g. "+4", if it has a number.
  var strength: String? {
    bonus.map(\.signed)
  }
}

extension Int {
  /// With its sign: "+4", "−2" or "0".
  var signed: String {
    guard self != 0 else {
      return "0"
    }
    return self > 0
      ? "+\(self)" : "−\(magnitude)"
  }

  /// The nearest number within `bounds`.
  func held(
    to bounds: ClosedRange<Int>
  ) -> Int {
    Swift.min(
      Swift.max(self, bounds.lowerBound),
      bounds.upperBound
    )
  }
}

/// A list of skills: the character's, or a
/// companion's. Names match trimmed, in
/// any case.
extension [Trait] {
  /// The skill named `name`, if it's here.
  func named(_ name: String) -> Trait? {
    (try? slot(of: name)).map { self[$0] }
  }

  /// Adds `entry` if there are fewer than
  /// `most`, or changes the one of its
  /// name, which keeps its number if
  /// `entry` has none.
  mutating func learn(
    _ entry: Trait,
    most: Int
  ) throws {
    if let slot = try? slot(
      of: entry.name
    ) {
      let old = self[slot]
      self[slot] = entry
      self[slot].bonus = entry.bonus
        ?? old.bonus
      return
    }
    guard count < most else {
      throw LedgerError.tooMany(entry.name)
    }
    append(entry)
  }

  /// `name`, or with a number if an entry
  /// has it.
  func free(_ name: String) -> String {
    // Room for the number.
    let short = name
      .cut(to: Trait.nameLength - 4)
    var title = short
    var count = 1
    while (try? slot(of: title)) != nil {
      count += 1
      title = "\(short) \(count)"
    }
    return title
  }

  mutating func forget(
    _ name: String
  ) throws {
    remove(at: try slot(of: name))
  }

  /// Sets the number of the skill `name`.
  mutating func rate(
    _ name: String,
    _ bonus: Int
  ) throws {
    self[try slot(of: name)].bonus = bonus
      .held(to: Trait.bounds)
  }

  private func slot(
    of name: String
  ) throws -> Int {
    let key = name
      .cut(to: Trait.nameLength)
      .lowercased()
    let slot = firstIndex {
      $0.name.lowercased() == key
    }
    guard let slot else {
      throw LedgerError.missing(name)
    }
    return slot
  }
}

extension Companion {
  /// Applies `power` to their skills. They
  /// have no pools: a skill of theirs
  /// draws on none, and a change to one
  /// is refused.
  mutating func apply(
    _ power: Power
  ) throws {
    switch power {
    case .learn(let trait):
      guard var entry = trait.kept else {
        throw LedgerError.missing(
          trait.name
        )
      }
      entry.pool = nil
      entry.cost = nil
      try traits.learn(
        entry, most: Trait.few
      )
    case .forget(let name):
      try traits.forget(name)
    case let .rate(name, bonus, _):
      try traits.rate(name, bonus)
    case let .spend(pool, _),
      let .restore(pool, _, _),
      let .grow(pool, _, _):
      throw LedgerError.missing(pool)
    }
  }
}

extension Save {
  /// The companions with any skills, for
  /// the skills screen.
  var skilled: [Companion] {
    party.filter { !$0.traits.isEmpty }
  }

  /// What `who` can do: the character's
  /// skills (`nil`), or those of anyone
  /// with a sheet. None for anyone else.
  func skills(
    of who: String?
  ) -> [Trait] {
    guard let who else {
      return traits
    }
    return person(who)?.traits ?? []
  }

  /// `effects` as the story shows them
  /// once they're applied: a skill whose
  /// number changed says from what to
  /// what, one rated as it was says
  /// nothing, and a lasting harm that's
  /// over has the name it had.
  func spelling(
    _ effects: [Effect]
  ) throws -> [Effect] {
    var save = self
    var told: [Effect] = []
    for effect in effects {
      let next = try save.applying([effect])
      told += effect.spelled(
        from: save, to: next
      )
      save = next
    }
    return told
  }
}

private extension Power {
  /// The skill whose number it may move.
  var numbered: String? {
    switch self {
    case .learn(let trait):
      trait.name
    case .rate(let name, _, _):
      name
    case .forget, .spend, .restore, .grow:
      nil
    }
  }
}

private extension Effect {
  /// The skill it changes, and whose, if
  /// it's a change to one that may move
  /// its number.
  var skilled:
    (who: String?, name: String)? {
    switch self {
    case .power(let power):
      power.numbered.map {
        (who: nil, name: $0)
      }
    case let .teach(who, power):
      power.numbered.map {
        (who: who, name: $0)
      }
    default:
      nil
    }
  }

  /// Whether it only sets a number.
  var isRating: Bool {
    switch self {
    case .power(.rate), .teach(_, .rate):
      true
    default:
      false
    }
  }

  /// This change, from `old` to `new`, as
  /// the story shows it
  /// (`Save.spelling`).
  func spelled(
    from old: Save,
    to new: Save
  ) -> [Effect] {
    // Who's here is told, not listed, and
    // no log keeps what's on their sheets.
    switch self {
    case .sheet, .search:
      return []
    case .leave(let who)
      where !old.isAlly(who):
      return []
    default:
      break
    }
    if case .relieve(let name) = self,
      let slot = old.conditions.slot(
        of: name
      ) {
      return [
        .relieve(old.conditions[slot].name),
      ]
    }
    guard let (who, name) = skilled,
      let was = old.skills(of: who)
        .named(name),
      let now = new.skills(of: who)
        .named(name)
    else { return [self] }
    let start = was.bonus ?? 0
    let end = now.bonus ?? 0
    var told = isRating ? [] : [self]
    if start != end {
      let change = Power.rate(
        skill: now.name,
        bonus: end,
        from: start
      )
      told.append(
        who.map { .teach($0, change) }
          ?? .power(change)
      )
    }
    return told
  }
}
