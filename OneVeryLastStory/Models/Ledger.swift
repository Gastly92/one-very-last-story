/// Why the ledger refused a change.
enum LedgerError: Error, Equatable {
  /// A quantity of zero or less.
  case notPositive
  /// Not enough of this item (or none).
  case missing(String)
  /// More of this item than can be
  /// counted.
  case tooMany(String)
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
    case let .add(item, count):
      try add(item, Self.positive(count))
    case let .use(item, count):
      try use(item, Self.positive(count))
    case .hurt(let amount):
      let loss = try Self.positive(amount)
      health -= min(loss, max(health, 0))
    case .heal(let amount):
      let gain = try Self.positive(amount)
      let room = max(maxHealth - health, 0)
      health += min(gain, room)
    case let .move(item, place):
      try move(item, to: place)
    }
  }

  /// Moves `item` (all of it) to `place`,
  /// or back in the pack.
  private mutating func move(
    _ item: String,
    to place: String?
  ) throws {
    let slot = items.firstIndex {
      $0.item == item
    }
    guard let slot else {
      throw LedgerError.missing(item)
    }
    items[slot].place = place
  }

  private mutating func add(
    _ item: String,
    _ count: Int
  ) throws {
    if let slot = items.firstIndex(where: {
      $0.item == item
    }) {
      let sum = items[slot].count
        .addingReportingOverflow(count)
      guard !sum.overflow else {
        throw LedgerError.tooMany(item)
      }
      items[slot].count = sum.partialValue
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
