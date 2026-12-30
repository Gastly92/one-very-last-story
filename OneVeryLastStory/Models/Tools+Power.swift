/// A skill, ability or passive as the
/// tools write it (`learn`, `forget`,
/// `rate`, and a new adventure's `begin`).
/// A kind the app doesn't know is a skill.
struct ToolTrait: Codable, Equatable,
  Sendable {
  let name: String
  var kind: String?
  var note: String?
  var pool: String?
  var cost: Int?
  var bonus: Int?

  var trait: Trait {
    Trait(
      name: name,
      kind: Trait.Kind(
        rawValue: kind ?? ""
      ) ?? .skill,
      note: note ?? "",
      pool: pool,
      cost: cost,
      bonus: bonus
    )
  }

  init(_ trait: Trait) {
    name = trait.name
    kind = trait.kind.rawValue
    note = trait.note
    pool = trait.pool
    cost = trait.cost
    bonus = trait.bonus
  }
}

extension Power {
  /// The tools' kind for this change.
  var kind: String {
    switch self {
    case .spend:
      "spend"
    case .restore:
      "restore"
    case .grow:
      "grow"
    case .learn:
      "learn"
    case .forget:
      "forget"
    case .rate:
      "rate"
    }
  }

  /// The pool and amount, for the changes
  /// that have them.
  var draw: (pool: String, amount: Int)? {
    switch self {
    case let .spend(pool, amount),
      let .restore(pool, amount, _),
      let .grow(pool, amount, _):
      (pool: pool, amount: amount)
    case .learn, .forget, .rate:
      nil
    }
  }

  /// How a pool that grew comes back.
  var refill: Refill? {
    if case let .grow(_, _, way) = self {
      return way
    }
    return nil
  }

  /// The trait, for `learn` and (by name
  /// alone) `forget`, and `rate` with its
  /// new number.
  var trait: ToolTrait? {
    switch self {
    case .learn(let trait):
      ToolTrait(trait)
    case .forget(let name):
      ToolTrait(
        Trait(
          name: name, kind: .skill, note: ""
        )
      )
    case let .rate(name, bonus, _):
      ToolTrait(
        Trait(
          name: name,
          kind: .skill,
          note: "",
          bonus: bonus
        )
      )
    case .spend, .restore, .grow:
      nil
    }
  }
}

extension ToolEffect {
  init(changing power: Power) {
    kind = power.kind
    amount = power.draw?.amount
    pool = power.draw?.pool
    skill = power.trait
    refill = power.refill
  }

  /// The change to pools or skills this
  /// is; `nil` if its kind is another (or
  /// it's a `learn` with no named skill or
  /// a `rate` with no number, which no
  /// other kind takes either);
  /// `ToolError.invalid` if it lacks a
  /// named pool and an amount, or a
  /// `forget` or a `rate` its skill's
  /// name.
  func power() throws -> Power? {
    let well = (pool ?? "")
      .cut(to: Pool.nameLength)
    let name = (skill?.name ?? "")
      .cut(to: Trait.nameLength)
    let power: Power? = switch kind {
    case "spend":
      .spend(pool: well, amount: amount ?? 0)
    case "restore":
      .restore(
        pool: well, amount: amount ?? 0
      )
    case "grow":
      .grow(
        pool: well,
        amount: amount ?? 0,
        refill: refill?.kept
      )
    case "learn":
      skill?.trait.kept.map(Power.learn)
    case "forget":
      .forget(name)
    case "rate":
      skill?.bonus.map {
        .rate(skill: name, bonus: $0)
      }
    default:
      nil
    }
    guard let power else {
      return nil
    }
    let named = power.draw.map {
      !$0.pool.isEmpty && amount != nil
    } ?? !name.isEmpty
    guard named else {
      throw ToolError.invalid(kind)
    }
    return power
  }
}
