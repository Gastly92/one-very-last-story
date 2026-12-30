/// Why the ledger refused a change.
enum LedgerError: Error, Equatable {
  /// A quantity of zero or less.
  case notPositive
  /// Not enough of this item (or none), or
  /// no companion, pool or skill of this
  /// name (or too little in the pool).
  case missing(String)
  /// More of this item than can be
  /// counted, or one companion, pool or
  /// skill too many.
  case tooMany(String)
  /// The character's last layer: there's
  /// always one for harm to meet.
  case lastLayer(String)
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
    case .hurt(let amount):
      harm(try Self.positive(amount))
    case .heal(let amount):
      mend(try Self.positive(amount))
    case .layer(let cover):
      try apply(cover)
    case .afflict(let condition):
      try afflict(condition)
    case .relieve(let name):
      try relieve(name)
    case .need(let want):
      try apply(want)
    case .join(let who):
      _ = try joining(who)
    case .leave(let who):
      party.remove(at: try seat(who))
    case let .ally(who, trade):
      try change(who, trade)
    case .power(let power):
      try apply(power)
    case let .teach(who, power):
      let slot = try seat(who)
      try party[slot].apply(power)
    case .limit(let most):
      cap(most)
    case let .detail(item, detail):
      try items.apply(
        .detail(item: item, detail)
      )
    case let .add(item, count):
      try items.apply(
        .add(item: item, count: count)
      )
    case let .use(item, count):
      try items.apply(
        .use(item: item, count: count)
      )
    case let .move(item, place):
      try items.apply(
        .move(item: item, place: place)
      )
    }
  }

  /// Changes what `who` carries. Someone
  /// given a thing joins the party if they
  /// weren't in it; to use or move one,
  /// they must be.
  private mutating func change(
    _ who: String,
    _ trade: Trade
  ) throws {
    var slot = member(who)
    if case .add = trade {
      slot = try joining(who)
    }
    guard let slot else {
      throw LedgerError.missing(who)
    }
    try party[slot].items.apply(trade)
  }

  /// Where `who` is in the party, joining
  /// it if they weren't in it and there's
  /// room.
  private mutating func joining(
    _ who: String
  ) throws -> Int {
    if let slot = member(who) {
      return slot
    }
    guard party.count < Companion.most else {
      throw LedgerError.tooMany(who)
    }
    party.append(
      Companion(name: who, items: [])
    )
    return party.count - 1
  }

  /// Where `who` is in the party.
  private func seat(
    _ who: String
  ) throws -> Int {
    guard let slot = member(who) else {
      throw LedgerError.missing(who)
    }
    return slot
  }

  static func positive(
    _ amount: Int
  ) throws -> Int {
    guard amount > 0 else {
      throw LedgerError.notPositive
    }
    return amount
  }
}

extension [Stack] {
  /// Applies `trade` to these items: the
  /// character's, or a companion's.
  mutating func apply(
    _ trade: Trade
  ) throws {
    switch trade {
    case let .add(item, count):
      try add(item, Save.positive(count))
    case let .use(item, count):
      try use(item, Save.positive(count))
    case let .move(item, place):
      try move(item, to: place)
    case let .detail(item, detail):
      // Details of something that isn't
      // here are dropped, not refused: a
      // note is never worth a failed
      // turn.
      if let slot = try? slot(of: item) {
        self[slot] = self[slot]
          .noting(detail.kept)
      }
    }
  }

  /// Where `item` is.
  private func slot(
    of item: String
  ) throws -> Int {
    let slot = firstIndex {
      $0.item == item
    }
    guard let slot else {
      throw LedgerError.missing(item)
    }
    return slot
  }

  /// Moves `item` (all of it) to `place`,
  /// or back in the pack.
  private mutating func move(
    _ item: String,
    to place: String?
  ) throws {
    self[try slot(of: item)].place = place
  }

  private mutating func add(
    _ item: String,
    _ count: Int
  ) throws {
    if let slot = firstIndex(where: {
      $0.item == item
    }) {
      let sum = self[slot].count
        .addingReportingOverflow(count)
      guard !sum.overflow else {
        throw LedgerError.tooMany(item)
      }
      self[slot].count = sum.partialValue
    } else {
      append(Stack(item: item, count: count))
    }
  }

  private mutating func use(
    _ item: String,
    _ count: Int
  ) throws {
    let slot = firstIndex {
      $0.item == item
    }
    guard let slot,
      self[slot].count >= count
    else {
      throw LedgerError.missing(item)
    }
    self[slot].count -= count
    removeAll { $0.count < 1 }
  }
}
