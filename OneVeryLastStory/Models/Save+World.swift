/// The place at hand in the ledger: its
/// spots hold things as people do.
extension Save {
  /// Where the sheet that `trade` changes
  /// is, of `name`: a person's, or a
  /// spot's here.
  func sheet(
    of name: String,
    for trade: Trade
  ) -> WritableKeyPath<Self, Companion>? {
    spot(of: name, for: trade)
      ?? seat(of: name)
  }

  /// Where the spot `name` is, if `trade` is
  /// a change to it. If someone here has the
  /// same name, it's to whichever has the
  /// thing.
  func spot(
    of name: String,
    for trade: Trade
  ) -> WritableKeyPath<Self, Companion>? {
    guard let spot = nook(name) else {
      return nil
    }
    guard let one = person(name),
      !one.isAway
    else { return spot }
    return !one.has(trade)
      && self[keyPath: spot].has(trade)
      ? spot : nil
  }

  /// Where the spot `name` of the place at
  /// hand is.
  func nook(
    _ name: String
  ) -> WritableKeyPath<Self, Companion>? {
    world.spot.flatMap {
      nook(name, in: $0)
    }
  }

  /// Where the spot `name` of `place` is.
  func nook(
    _ name: String,
    in place: String
  ) -> WritableKeyPath<Self, Companion>? {
    guard let slot = world.slot(of: place)
    else { return nil }
    let key = name.lowercased()
    return world.places[slot].spots
      .firstIndex { $0.key == key }
      .map {
        \.world.places[slot].spots[$0]
      }
  }

  /// Applies `setting`.
  mutating func apply(
    _ setting: Setting
  ) throws {
    switch setting {
    case let .laid(place, door, old):
      world.lay(
        place, behind: door, instead: old
      )
    case let .went(name, minutes, foot):
      try go(to: name, foot ?? minutes)
    case .settled(let name):
      try world.arrive(name)
      settle()
    case .lost(let name):
      lose(name, with: [])
    case .spotted(let nook):
      world.note(nook)
    }
  }

  /// Takes the character to where the story
  /// says they are, `name`, made or not.
  /// Those who were here stay behind, but
  /// not those the story just `met`: they're
  /// where it is now.
  mutating func lose(
    _ name: String,
    with met: [String]
  ) {
    let left = world.whereabouts
    world.lose(name)
    leave(left, but: met)
    settle()
  }

  /// Leaves whoever isn't with the character
  /// at the place `left`, but those in `met`
  /// (keys), and meets those who were left
  /// where the character is now.
  mutating func leave(
    _ left: String?,
    but met: [String] = []
  ) {
    for other in others.indices
    where !others[other].isAway
      && !met.contains(others[other].key) {
      others[other].isAway = true
      others[other].haunt = left
    }
    guard let place = world.whereabouts
    else { return }
    for other in others.indices
    where others[other].haunt == place {
      others[other].isAway = false
      others[other].haunt = nil
    }
  }

  /// Meets those the Keeper put in the place
  /// at hand, once.
  private mutating func settle() {
    guard let slot = world.spot
      .flatMap(world.slot)
    else { return }
    let folk = world.places[slot].folk
    world.places[slot].folk = []
    for newcomer in folk {
      // One too many just isn't there.
      try? enter(newcomer)
    }
  }

  /// Takes the character, and those with
  /// them, to `name`. Whoever else was here
  /// stays behind, and is there when the
  /// character comes back.
  private mutating func go(
    to name: String,
    _ minutes: Int
  ) throws {
    let left = world.whereabouts
    try world.arrive(name, minutes)
    leave(left)
    settle()
  }
}

private extension Companion {
  /// Whether they have what `trade` takes
  /// or changes.
  func has(_ trade: Trade) -> Bool {
    switch trade {
    case .use(let item, _),
      .move(let item, _),
      .detail(let item, _):
      items.contains { $0.item == item }
    case .layer(let cover):
      layers.slot(of: cover.name) != nil
    case .add, .heal:
      false
    }
  }
}

extension World {
  /// What people are left at, wherever the
  /// character is: the key of the place, or
  /// of what the story calls it.
  var whereabouts: String? {
    spot ?? lead?.folded
  }
}

extension Setting {
  /// Where it takes the character, e.g. "Now
  /// at: The crypt"; the rest isn't shown.
  var receipt: String {
    switch self {
    case .went(let name, _, _):
      String(localized: "Now at: \(name)")
    case .laid(let place, _, _):
      place.name
    case .settled(let name),
      .lost(let name):
      name
    case .spotted(let nook):
      nook.name
    }
  }
}

extension Effect {
  /// Whether it takes the character to
  /// another place.
  var isGoing: Bool {
    if case .place(.went) = self {
      return true
    }
    return false
  }
}

/// A change with the spot of the place at
/// hand it's to, if it's to one: the keys
/// of both.
struct Owned {
  let effect: Effect
  let place: String?
  let spot: String?

  /// The spot, if the change takes something
  /// from it or opens it.
  var touched: String? {
    switch effect {
    case .ally(_, .use), .ally(_, .move),
      .ally(_, .layer(.lose)):
      spot
    default:
      nil
    }
  }
}

extension Save {
  /// `effects`, each with the spot it's to:
  /// as the ledger finds it once those
  /// before it are done. One the ledger
  /// refuses is passed over.
  func owned(
    _ effects: [Effect]
  ) -> [Owned] {
    var now = self
    return effects.map { effect in
      let one = Owned(
        effect: effect,
        place: now.world.spot,
        spot: now.spot(of: effect)
      )
      now = (try? now.applying([effect]))
        ?? now
      return one
    }
  }

  private func spot(
    of effect: Effect
  ) -> String? {
    guard case let .ally(who, trade) = effect
    else { return nil }
    return spot(of: who, for: trade)
      .map { self[keyPath: $0].key }
  }
}
