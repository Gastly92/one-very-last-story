/// A skill, ability or passive as the
/// tools write it (`learn`, `forget`, and
/// a new adventure's `begin`). A kind the
/// app doesn't know is a skill.
struct ToolTrait: Codable, Equatable,
  Sendable {
  let name: String
  var kind: String?
  var note: String?
  var pool: String?
  var cost: Int?

  var trait: Trait {
    Trait(
      name: name,
      kind: Trait.Kind(
        rawValue: kind ?? ""
      ) ?? .skill,
      note: note ?? "",
      pool: pool,
      cost: cost
    )
  }

  init(_ trait: Trait) {
    name = trait.name
    kind = trait.kind.rawValue
    note = trait.note
    pool = trait.pool
    cost = trait.cost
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
    }
  }

  /// The pool and amount, for the changes
  /// that have them.
  var draw: (pool: String, amount: Int)? {
    switch self {
    case let .spend(pool, amount),
      let .restore(pool, amount),
      let .grow(pool, amount):
      (pool: pool, amount: amount)
    case .learn, .forget:
      nil
    }
  }

  /// The trait, for `learn` and (by name
  /// alone) `forget`.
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
    case .spend, .restore, .grow:
      nil
    }
  }
}

extension ToolEffect {
  /// The change to pools or skills this
  /// is; `nil` if its kind is another (or
  /// it's a `learn` with no named skill,
  /// which no other kind takes either);
  /// `ToolError.invalid` if it lacks a
  /// named pool and an amount, or a
  /// `forget` its skill's name.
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
      .grow(pool: well, amount: amount ?? 0)
    case "learn":
      skill?.trait.kept.map(Power.learn)
    case "forget":
      .forget(name)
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
