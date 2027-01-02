/// A thing on someone's sheet that can't be
/// seen on them (since 0.13.0). The Keeper
/// puts it there, and only the app and the
/// Keeper's side know: no screen shows it
/// and the narrator isn't told, until a
/// search finds it (`Frisk`).
struct Secret: Codable, Equatable, Sendable {
  /// How hard one can be to find.
  static let bounds = 1...25
  /// How much easier it is to see that
  /// something's off than to find it.
  static let hint = 5

  /// What it is, with where they keep it.
  var stack: Stack
  /// What a search of them must reach.
  let target: Int
  /// Who in a crowd has it, counted from 0
  /// in the order they're searched. `nil`:
  /// whoever is searched.
  var holder: Int?
  /// The die it hurts with, if it's a trap
  /// (since 0.14.0): not to be taken, and
  /// whoever misses it sets it off.
  var die: Int?
  /// What one who looks round carefully sees
  /// of it: scratches by the hearth.
  var sign: String?

  /// Whether a look round that comes to
  /// `total` shows its sign.
  func shows(at total: Int) -> Bool {
    sign != nil
      && total + Self.hint >= target
  }
}

/// What came of a search, as the ledger
/// takes it: the hidden things of `who`
/// that are now known, and how many of a
/// crowd were gone through.
struct Found: Codable, Equatable, Sendable {
  let who: String
  /// The key of the place it's a spot of,
  /// if it is one: a person, or a spot
  /// elsewhere, may share its name.
  var place: String?
  var items: [String] = []
  var members = 1
  /// The traps that are no longer hidden:
  /// noticed, or gone off.
  var traps: [String] = []
  /// What can be told by looking, from now
  /// on.
  var signs: [String] = []
  /// What they gave earlier in the turn
  /// (since 0.18.1), which wasn't there to
  /// find: it stays hidden until the turn
  /// is over and it's taken off them
  /// (`Save.settle`).
  var given: [Stack]?
}

extension Companion {
  /// What a search of `members` more of
  /// them finds, if it comes to `total`.
  func hidden(
    within total: Int,
    of members: Int
  ) -> [Secret] {
    secrets.filter {
      total >= $0.target
        && isReached($0, by: members)
    }
  }

  /// The first trap that a search coming to
  /// `total` misses.
  func missed(at total: Int) -> Secret? {
    secrets.first {
      $0.die != nil && total < $0.target
    }
  }

  /// Whether whoever has `secret` is among
  /// the next `members` searched. Once all
  /// of them were, it starts over.
  private func isReached(
    _ secret: Secret,
    by members: Int
  ) -> Bool {
    guard let holder = secret.holder else {
      return true
    }
    let next = searched % count
    return (holder - next + count) % count
      < members
  }

  /// Puts what a search found among what
  /// can be seen on them.
  mutating func reveal(_ found: Found) {
    searched += found.members
    let held = (found.given ?? []).flatMap {
      give($0.item, count: $0.count)
    }
    for secret in secrets
    where found.items.contains(
      secret.stack.item
    ) {
      let stack = secret.stack
      let isKnown = items.contains {
        $0.item == stack.item
      }
      if isKnown {
        try? items.apply(
          .add(
            item: stack.item,
            count: stack.count
          )
        )
      } else {
        items.append(stack)
      }
    }
    let known = found.items + found.traps
    secrets.removeAll {
      known.contains($0.stack.item)
    }
    secrets += held
    for slot in secrets.indices
    where found.signs.contains(
      secrets[slot].sign ?? ""
    ) {
      secrets[slot].sign = nil
    }
    note = ([note] + found.signs)
      .filter { !$0.isEmpty }
      .joined(separator: "; ")
  }

  /// The sheet with nothing hidden: what
  /// they know themselves.
  var opened: Self {
    var known = self
    known.reveal(
      Found(
        who: name,
        items: secrets.map(\.stack.item)
      )
    )
    return known
  }
}

extension Save {
  /// Applies a search; dropped if they've
  /// gone meanwhile.
  mutating func reveal(_ found: Found) {
    let seat = found.place.map {
      nook(found.who, in: $0)
    } ?? seat(of: found.who)
    if let seat {
      self[keyPath: seat].reveal(found)
    }
  }
}

extension Effect {
  /// Whether it's the app's own word on
  /// someone's sheet, and no change to show
  /// or to argue over.
  var isInner: Bool {
    switch self {
    case .sheet, .search, .place:
      true
    default:
      false
    }
  }

  /// Whether it says who's here and what
  /// they have, before anything is done
  /// about it. So does what they do about a
  /// quest: it stands, whatever becomes of
  /// the turn's other changes.
  var isMeeting: Bool {
    switch self {
    case .enter, .quest:
      true
    default:
      isInner && !isGoing
    }
  }

  /// Whether it's about a quest or a game:
  /// nothing for a correction to change.
  var isDeed: Bool {
    switch self {
    case .quest, .game:
      true
    default:
      false
    }
  }

  var isGame: Bool {
    if case .game = self {
      return true
    }
    return false
  }
}

extension TurnRunner {
  /// `made`, with the one in each crowd who
  /// has what only one of them has drawn by
  /// the app: not even the Keeper knows.
  func deal(
    _ made: [Companion],
    for casting: Casting
  ) -> [Companion] {
    made.map { one in
      let size = casting.people.first {
        $0.key == one.key
      }?.count ?? 1
      var dealt = one
      for slot in one.secrets.indices
      where one.secrets[slot].holder
        != nil {
        dealt.secrets[slot].holder =
          size > 1 ? cast(size) - 1 : nil
      }
      return dealt
    }
  }
}
