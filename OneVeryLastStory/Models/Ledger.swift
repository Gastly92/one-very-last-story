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
  /// No one and no spot here is called
  /// this (since 0.18.0).
  case stranger(String)
  /// A place or a spot, where only someone
  /// will do (since 0.18.0).
  case notSomeone(String)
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
      layers.mend(try Self.positive(amount))
    case .layer(let cover):
      try layers.apply(cover)
    case .afflict(let condition):
      try afflict(condition)
    case .relieve(let name):
      try relieve(name)
    case .need(let want):
      try apply(want)
    case .join(let who):
      try joining(who)
    case .leave(let who):
      try depart(who)
    case .enter(let newcomer):
      try enter(newcomer)
    case .sheet(let made):
      fill(from: made)
    case .search(let found):
      reveal(found)
    case .place(let setting):
      try apply(setting)
    case .soul(let soul):
      try apply(soul)
    case .quest(let deed):
      try apply(deed)
    case .game(let play):
      apply(play)
    case let .ally(who, trade):
      try change(who, trade)
    case .power(let power):
      try apply(power)
    case let .teach(who, power):
      let seat = try seated(who)
      try self[keyPath: seat].apply(power)
    case .limit(let most):
      cap(most)
    case .add, .use, .move, .detail:
      if let trade = Trade(effect) {
        try items.apply(trade)
      }
    }
  }

  /// Changes what `who` carries, or their
  /// layers. They need a sheet, and to be
  /// here; a thing can also be left in the
  /// place at hand, by its name. (Until
  /// 0.17.0 whoever was given a thing joined
  /// the party, so a roof did too.) A layer
  /// of theirs only changes once the Keeper
  /// has made them.
  private mutating func change(
    _ who: String,
    _ trade: Trade
  ) throws {
    if case .add = trade,
      sheet(of: who, for: trade) == nil {
      try lay(down: who)
    }
    let spot = spot(of: who, for: trade)
    guard let seat = spot ?? seat(of: who)
    else {
      throw LedgerError.missing(who)
    }
    guard !self[keyPath: seat].isAway else {
      throw LedgerError.missing(who)
    }
    switch trade {
    case .heal where isFallen(who),
      .layer where isFallen(who):
      // Nothing on them mends.
      throw LedgerError.missing(who)
    case .heal(let amount):
      self[keyPath: seat].layers.mend(
        try Self.positive(amount)
      )
    case .layer(let cover):
      guard self[keyPath: seat].isMade else {
        throw LedgerError.missing(cover.name)
      }
      if case .lose(let name) = cover,
        spot != nil,
        let slot = self[keyPath: seat]
          .layers.slot(of: name) {
        // All that's in the way of a spot
        // can go.
        self[keyPath: seat].layers
          .remove(at: slot)
        return
      }
      try self[keyPath: seat].layers
        .apply(cover)
    case .add, .use, .move, .detail:
      try self[keyPath: seat].items
        .apply(trade)
    }
  }

  /// Has `who` join the party, with their
  /// sheet if they have one, unless they're
  /// in it.
  private mutating func joining(
    _ who: String
  ) throws {
    if isAlly(who) {
      return
    }
    try checkSomeone(who)
    guard party.count < Companion.most else {
      throw LedgerError.tooMany(who)
    }
    var ally = person(who)
      ?? Companion(name: who, items: [])
    ally.isAway = false
    others.removeAll { $0.key == ally.key }
    party.append(ally)
  }

  /// Puts `made` on their sheet; dropped if
  /// they've gone meanwhile.
  private mutating func fill(
    from made: Companion
  ) {
    if let seat = seat(of: made.name) {
      self[keyPath: seat].fill(from: made)
    }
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
    case .heal, .layer:
      // Not a thing (`Save.change`).
      break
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
    // What was left there goes first.
    let left = (self[slot].stored ?? 0)
      - count
    self[slot].stored = left > 0 ? left : nil
    removeAll { $0.count < 1 }
  }
}
