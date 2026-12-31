/// The place at hand in the ledger: its
/// spots hold things as people do.
extension Save {
  /// Where the sheet called `name` is: a
  /// person's, or a spot's here.
  func sheet(
    of name: String
  ) -> WritableKeyPath<Self, Companion>? {
    seat(of: name) ?? nook(name)
  }

  /// Where the spot `name` of the place at
  /// hand is.
  func nook(
    _ name: String
  ) -> WritableKeyPath<Self, Companion>? {
    guard let slot = world.spot
      .flatMap(world.slot)
    else { return nil }
    let key = name.lowercased()
    return world.places[slot].spots
      .firstIndex { $0.key == key }
      .map {
        \.world.places[slot].spots[$0]
      }
  }

  /// Which layer of the spot `who` here is
  /// called `name`, if `who` is a spot.
  func open(
    _ who: String,
    _ name: String
  ) -> Int? {
    guard seat(of: who) == nil,
      let spot = nook(who)
    else { return nil }
    return self[keyPath: spot].layers
      .slot(of: name)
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
    case let .went(name, minutes):
      try go(to: name, minutes)
    case .settled(let name):
      try world.arrive(name)
    case .lost(let name):
      world.lose(name)
    case .spotted(let nook):
      world.note(nook)
    }
  }

  /// Leaves whoever isn't with the character
  /// at the place `left`, and meets those
  /// who were left where the character is
  /// now.
  mutating func leave(_ left: String?) {
    for other in others.indices {
      if !others[other].isAway {
        others[other].isAway = true
        others[other].haunt = left
      } else if others[other].haunt
        == world.spot {
        others[other].isAway = false
        others[other].haunt = nil
      }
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
    let left = world.spot
    try world.arrive(name, minutes)
    guard let slot = world.slot(of: name),
      world.spot != left
    else { return }
    leave(left)
    let folk = world.places[slot].folk
    world.places[slot].folk = []
    for newcomer in folk {
      // One too many just isn't there.
      try? enter(newcomer)
    }
  }
}

extension Setting {
  /// Where it takes the character, e.g. "Now
  /// at: The crypt"; the rest isn't shown.
  var receipt: String {
    switch self {
    case .went(let name, _):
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
