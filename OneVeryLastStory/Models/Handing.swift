/// What one change hands from someone, or a
/// spot, to another: the places of its two
/// sides among the changes made together.
private struct Handing {
  let use: Int
  let add: Int
  let count: Int
}

extension Save {
  /// The save after `pending`'s changes,
  /// with what was left in spots, and taken
  /// from them, known for it (`handing`).
  func played(
    _ pending: Pending
  ) throws -> Self {
    var next = self
    for stage in pending.stages {
      next = try next.handing(stage.effects)
      next.settle(stage.effects)
    }
    return try next.applying(pending.closing)
  }

  /// Takes off what's hidden here the things
  /// `effects` has the character, or someone
  /// with them, gain with no one giving them
  /// up: a reward paid was on whoever paid
  /// it, and can't be found there again.
  mutating func settle(_ effects: [Effect]) {
    var due: [String: Int] = [:]
    let trades = owned(effects)
      .compactMap(\.trading)
    for trade in trades {
      let isOurs = trade.who.isEmpty
        || isAlly(trade.who)
      if !trade.isGain {
        due[trade.item, default: 0] -=
          trade.count
      } else if isOurs {
        due[trade.item, default: 0] +=
          trade.count
      }
    }
    for other in others.indices
      where !others[other].isAway {
      others[other].pay(&due)
    }
    guard let slot = world.spot.flatMap(
      world.slot
    ) else { return }
    let spots = world.places[slot].spots
    for spot in spots.indices {
      world.places[slot].spots[spot].pay(
        &due
      )
    }
  }

  /// The save after `effects`, made
  /// together, in order. A thing that goes
  /// into a spot keeps what its giver knew,
  /// and counts as left there if it was the
  /// character's, or came from where they'd
  /// left it; out of a spot, whoever gets
  /// it knows what was known of it there.
  func handing(
    _ effects: [Effect]
  ) throws -> Self {
    let pairs = handings(in: effects)
    var next = self
    var held: [Int: Stack] = [:]
    for (slot, effect) in
      effects.enumerated() {
      for pair in pairs
        where min(pair.use, pair.add)
        == slot {
        // Once: what's shared out of it
        // isn't there for the next getter.
        held[pair.use] = held[pair.use]
          ?? next.parcel(effects[pair.use])
      }
      next = try next.applying([effect])
      for pair in pairs
        where pair.add == slot {
        guard let stack = held[pair.use]
        else { continue }
        let theirs = min(
          stack.stored ?? 0, pair.count
        )
        held[pair.use]?.stored =
          (stack.stored ?? 0) - theirs
        next.unpack(
          stack, theirs, by: effect
        )
      }
    }
    return next
  }

  /// Each thing given up in `effects` with
  /// who, or which spot, gets it there: by
  /// its exact name first, then, of what's
  /// left, by one spelled another way.
  private func handings(
    in effects: [Effect]
  ) -> [Handing] {
    let trades = owned(effects)
      .map(\.trading)
    var left = trades.map { $0?.count ?? 0 }
    var pairs: [Handing] = []
    for isExact in [true, false] {
      for use in trades.indices {
        for add in trades.indices {
          guard let giver = trades[use],
            giver.isHanding(to: trades[add]),
            !isExact || effects[use].thing
            == effects[add].thing
          else { continue }
          let count = min(
            left[use], left[add]
          )
          guard count > 0
          else { continue }
          left[use] -= count
          left[add] -= count
          pairs.append(
            Handing(
              use: use,
              add: add,
              count: count
            )
          )
        }
      }
    }
    return pairs
  }

  /// What `effect` takes from, with how
  /// many of it are the character's
  /// (`stored`): all, from those with them.
  private func parcel(
    _ effect: Effect
  ) -> Stack? {
    guard let seat = things(of: effect),
      var stack = self[keyPath: seat]
        .first(where: {
          $0.item == effect.thing
        })
    else { return nil }
    if isTheirs(effect) {
      stack.stored = stack.count
    }
    return stack
  }

  /// Notes what was known of `stack` on the
  /// one `effect` added to, and that
  /// `theirs` of it are the character's, if
  /// it's in a spot.
  private mutating func unpack(
    _ stack: Stack,
    _ theirs: Int,
    by effect: Effect
  ) {
    guard let seat = things(of: effect),
      let slot = self[keyPath: seat]
        .firstIndex(where: {
          $0.item == effect.thing
        })
    else { return }
    let old = self[keyPath: seat][slot]
    var next = old.recalling(stack)
    if isInSpot(effect) {
      let sum = (old.stored ?? 0) + theirs
      next.stored = sum > 0 ? sum : nil
    }
    self[keyPath: seat][slot] = next
  }

  /// The things `effect` changes: the
  /// character's, someone's or a spot's.
  private func things(
    of effect: Effect
  ) -> WritableKeyPath<Self, [Stack]>? {
    guard case let .ally(who, trade) = effect
    else { return \.items }
    return sheet(of: who, for: trade)?
      .appending(path: \.items)
  }

  private func isInSpot(
    _ effect: Effect
  ) -> Bool {
    guard case let .ally(who, trade) = effect
    else { return false }
    return spot(of: who, for: trade) != nil
  }

  /// Whether `effect` is the character's, or
  /// of someone with them.
  private func isTheirs(
    _ effect: Effect
  ) -> Bool {
    guard case .ally(let who, _) = effect
    else { return true }
    return !isInSpot(effect) && isAlly(who)
  }
}

private extension Trading {
  /// Whether this gives up what `other`, of
  /// someone else or another spot, gains.
  func isHanding(to other: Self?) -> Bool {
    guard let other else {
      return false
    }
    return !isGain && other.isGain
      && item == other.item
      && who != other.who
  }
}

extension Effect {
  /// The thing it adds or takes, spelled as
  /// the ledger looks it up.
  var thing: String? {
    switch self {
    case .add(let item, _),
      .use(let item, _),
      .ally(_, .add(let item, _)),
      .ally(_, .use(let item, _)):
      item
    default:
      nil
    }
  }
}

private extension Companion {
  /// Takes what's still `due` off what's
  /// hidden on them.
  mutating func pay(
    _ due: inout [String: Int]
  ) {
    for slot in secrets.indices
      where secrets[slot].die == nil {
      let stack = secrets[slot].stack
      let key = stack.item.folded
      let paid = min(
        max(due[key] ?? 0, 0), stack.count
      )
      due[key, default: 0] -= paid
      secrets[slot].stack.count -= paid
    }
    secrets.removeAll {
      !$0.stack.isCounted
    }
  }
}

private extension Stack {
  /// The stack with what's `known` about it,
  /// where it says nothing itself.
  func recalling(_ known: Self) -> Self {
    noting(known.detail).noting(detail)
  }
}
