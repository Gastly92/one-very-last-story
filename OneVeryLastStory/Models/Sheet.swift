import Foundation

/// Something the character's abilities
/// draw on, by the story's own name for
/// it (mana for spells, stamina for
/// feats): how much is left, how much it
/// holds when full, and how it refills
/// (`Refill`); growth makes it larger.
struct Pool: Codable, Equatable,
  Identifiable, Sendable {
  /// The most pools, the most one holds,
  /// and the longest name kept, in
  /// characters: a model sets them, so
  /// they're bounded.
  static let most = 6
  static let ceiling = 999
  static let nameLength = 40

  let name: String
  var now: Int
  var full: Int
  /// How it comes back (since 0.10.0), if
  /// the story said.
  var refill: Refill?

  var id: String { name }

  /// E.g. "4 of 6".
  var label: String {
    String(localized: "\(now) of \(full)")
  }
}

/// A skill, an ability or a passive the
/// character or a companion has, with the
/// narrator's note on it, its number if it
/// has one (`Trait.strength`), and for one
/// that draws on a pool, which and how
/// much.
struct Trait: Codable, Equatable,
  Identifiable, Sendable {
  enum Kind: String, Codable, CaseIterable,
    Sendable {
    case ability, skill, passive

    /// The skills screen's heading.
    var title: String {
      switch self {
      case .ability:
        String(localized: "Abilities")
      case .skill:
        String(localized: "Skills")
      case .passive:
        String(localized: "Passives")
      }
    }
  }

  /// The most kept, and the longest name
  /// and note, in characters.
  static let most = 30
  static let nameLength = 80
  static let noteLength = 200

  let name: String
  var kind: Kind
  var note: String
  var pool: String?
  var cost: Int?
  /// What it adds to a roll that leans on
  /// it (since 0.8.0), in `bounds`.
  var bonus: Int?

  var id: String { name }

  /// What it takes to use, e.g. "2 Mana",
  /// if it draws on a pool.
  var price: String? {
    guard let pool, let cost else {
      return nil
    }
    return String(
      localized: "\(cost) \(pool)"
    )
  }

  /// The entry as kept: trimmed and cut
  /// to the lengths above, with a cost
  /// only if it's at least one and names a
  /// pool, and a number held to `bounds`
  /// (0 is none: a model fills it in).
  /// `nil` without a name.
  var kept: Self? {
    let short = name.cut(to: Self.nameLength)
    guard !short.isEmpty else {
      return nil
    }
    let well = (pool ?? "")
      .cut(to: Pool.nameLength)
    let priced = !well.isEmpty
      && (cost ?? 0) > 0
    return Self(
      name: short,
      kind: kind,
      note: note.cut(to: Self.noteLength),
      pool: priced ? well : nil,
      cost: priced ? cost : nil,
      bonus: bonus == 0 ? nil
        : bonus?.held(to: Self.bounds)
    )
  }
}

/// One kind's traits, for the skills
/// screen.
struct TraitGroup: Identifiable {
  let kind: Trait.Kind
  let traits: [Trait]

  var id: String { kind.rawValue }
}

extension [Trait] {
  /// The traits by kind, in the order
  /// learned, leaving out kinds with none.
  var groups: [TraitGroup] {
    Trait.Kind.allCases.compactMap { kind in
      let found = filter { $0.kind == kind }
      guard !found.isEmpty else {
        return nil
      }
      return TraitGroup(
        kind: kind, traits: found
      )
    }
  }
}

/// A change to the character's pools and
/// skills: spending from a pool or
/// restoring it (or a need, whose receipt
/// says the `word` it came to), and
/// growth (a pool made
/// or made larger, a trait learned,
/// changed or lost). `rate` sets a
/// trait's number; the story's receipt
/// says what it was `from`
/// (`Save.spelling`).
enum Power: Codable, Equatable, Sendable {
  case spend(pool: String, amount: Int)
  case restore(
    pool: String,
    amount: Int,
    word: String? = nil
  )
  case grow(
    pool: String,
    amount: Int,
    refill: Refill? = nil
  )
  case learn(Trait)
  case forget(String)
  case rate(
    skill: String,
    bonus: Int,
    from: Int? = nil
  )

  /// What the change did, e.g. "Mana −2".
  var receipt: String {
    switch self {
    case let .spend(pool, amount):
      String(localized: "\(pool) −\(amount)")
    case let .restore(need, _, word?):
      String(localized: "\(need): \(word)")
    case let .restore(pool, amount, nil):
      String(localized: "\(pool) +\(amount)")
    case let .grow(pool, amount, _):
      String(
        localized: """
          \(pool) grows by \(amount)
          """
      )
    case .learn(let trait):
      trait.strength.map {
        String(localized: """
          Learned: \(trait.name) \($0)
          """)
      } ?? String(
        localized: "Learned: \(trait.name)"
      )
    case .forget(let name):
      String(localized: "Lost: \(name)")
    case let .rate(skill, bonus, from?):
      String(localized: """
        \(skill) \(from.signed) to \
        \(bonus.signed)
        """)
    case let .rate(skill, bonus, nil):
      String(localized: """
        \(skill) to \(bonus.signed)
        """)
    }
  }
}

extension String {
  /// Trimmed, and cut to `length`
  /// characters, after a whole word if
  /// there's one.
  func cut(to length: Int) -> String {
    let trimmed = trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    let kept = trimmed.prefix(length)
    let rest = trimmed.dropFirst(length)
    guard rest.first?.isWhitespace == false,
      let end = kept.lastIndex(
        where: \.isWhitespace
      )
    else { return String(kept) }
    return String(kept[..<end])
  }
}

extension Save {
  /// Applies `power`, by the ledger's
  /// rules: a pool pays only what it has,
  /// refills no further than full (or what
  /// a need weighing on it leaves:
  /// `weighed`), and grows to
  /// `Pool.ceiling` at most; a new pool
  /// starts full. What restores a need
  /// meets it. Names match trimmed, in any
  /// case.
  mutating func apply(
    _ power: Power
  ) throws {
    switch power {
    case let .spend(pool, amount):
      let slot = try well(pool)
      let cost = try Self.positive(amount)
      let held = weighed(pools[slot]).now
      guard held >= cost else {
        throw LedgerError.missing(pool)
      }
      pools[slot].now = held - cost
    case let .restore(name, amount, _):
      try restore(
        name, Self.positive(amount)
      )
    case let .grow(pool, amount, refill):
      try grow(pool, Self.positive(amount))
      if let way = refill?.kept {
        pools[try well(pool)].refill = way
      }
    case .learn(let trait):
      try learn(trait)
    case .forget(let name):
      try traits.forget(name)
    case let .rate(name, bonus, _):
      try traits.rate(name, bonus)
    }
  }

  /// Meets the need named `name`, or puts
  /// `amount` back in the pool.
  private mutating func restore(
    _ name: String,
    _ amount: Int
  ) throws {
    if let slot = needs.slot(of: name) {
      upkeep.needs[slot].meet(amount)
      return
    }
    let slot = try well(name)
    let room = weighed(pools[slot]).full
      - pools[slot].now
    pools[slot].now += max(
      0, min(amount, room)
    )
  }

  /// Whether there's a pool named `name`.
  func hasPool(_ name: String) -> Bool {
    (try? well(name)) != nil
  }

  /// Where the pool named `name` is.
  private func well(
    _ name: String
  ) throws -> Int {
    let key = name
      .cut(to: Pool.nameLength)
      .lowercased()
    let slot = pools.firstIndex {
      $0.name.lowercased() == key
    }
    guard let slot else {
      throw LedgerError.missing(name)
    }
    return slot
  }

  /// Makes the pool `name` larger by
  /// `amount`, with as much more in it; a
  /// new one starts that large, and full.
  private mutating func grow(
    _ name: String,
    _ amount: Int
  ) throws {
    if let slot = try? well(name) {
      let room = Pool.ceiling
        - pools[slot].full
      let more = min(amount, room)
      pools[slot].full += more
      pools[slot].now += more
      return
    }
    let short = name.cut(
      to: Pool.nameLength
    )
    guard !short.isEmpty else {
      throw LedgerError.missing(name)
    }
    guard pools.count < Pool.most,
      needs.slot(of: short) == nil
    else {
      throw LedgerError.tooMany(short)
    }
    let size = min(amount, Pool.ceiling)
    pools.append(
      Pool(
        name: short, now: size, full: size
      )
    )
  }

  /// Adds `trait`, or changes the one of
  /// its name. One that draws on a pool
  /// needs that pool to exist, and is
  /// kept under the pool's own name.
  private mutating func learn(
    _ trait: Trait
  ) throws {
    guard var entry = trait.kept else {
      throw LedgerError.missing(trait.name)
    }
    if let pool = entry.pool {
      entry.pool = pools[try well(pool)].name
    }
    try traits.learn(
      entry, most: Trait.most
    )
  }
}
