/// Why the ledger refused a change.
enum LedgerError: Error, Equatable {
  /// A quantity of zero or less.
  case notPositive
  case notEnoughGold
  /// Not enough of this item (or none).
  case missing(String)
}

extension Save {
  /// The save with `effects` applied, all or
  /// nothing: if any is refused, this
  /// throws and nothing changes. Stacks
  /// that run out are removed.
  func applying(
    _ effects: [Effect]
  ) throws -> Self {
    var next = self
    for effect in effects {
      try next.apply(effect)
    }
    return next
  }

  private mutating func apply(
    _ effect: Effect
  ) throws {
    switch effect {
    case .gainGold(let amount):
      gold += try Self.positive(amount)
    case .spendGold(let amount):
      guard try Self.positive(amount) <= gold
      else {
        throw LedgerError.notEnoughGold
      }
      gold -= amount
    case let .add(item, count):
      try add(item, Self.positive(count))
    case let .use(item, count):
      try use(item, Self.positive(count))
    case .hurt(let amount):
      let loss = try Self.positive(amount)
      health = max(health - loss, 0)
    case .heal(let amount):
      let gain = try Self.positive(amount)
      health = min(health + gain, maxHealth)
    }
  }

  private mutating func add(
    _ item: String,
    _ count: Int
  ) {
    if let slot = items.firstIndex(where: {
      $0.item == item
    }) {
      items[slot].count += count
    } else {
      items.append(
        Stack(item: item, count: count)
      )
    }
  }

  private mutating func use(
    _ item: String,
    _ count: Int
  ) throws {
    let slot = items.firstIndex {
      $0.item == item
    }
    guard let slot,
      items[slot].count >= count
    else {
      throw LedgerError.missing(item)
    }
    items[slot].count -= count
    items.removeAll { $0.count < 1 }
  }

  private static func positive(
    _ amount: Int
  ) throws -> Int {
    guard amount > 0 else {
      throw LedgerError.notPositive
    }
    return amount
  }
}
