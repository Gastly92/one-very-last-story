/// A thing on someone's sheet that can't be
/// seen on them (since 0.13.0). The Keeper
/// puts it there, and only the app and the
/// Keeper's side know: no screen shows it
/// and the narrator isn't told, until a
/// search finds it (`Frisk`).
struct Secret: Codable, Equatable, Sendable {
  /// How hard one can be to find.
  static let bounds = 2...25

  /// What it is, with where they keep it.
  let stack: Stack
  /// What a search of them must reach.
  let target: Int
  /// Who in a crowd has it, counted from 0
  /// in the order they're searched. `nil`:
  /// whoever is searched.
  var holder: Int?
}

/// What came of a search, as the ledger
/// takes it: the hidden things of `who`
/// that are now known, and how many of a
/// crowd were gone through.
struct Found: Codable, Equatable, Sendable {
  let who: String
  var items: [String] = []
  var members = 1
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
    secrets.removeAll {
      found.items.contains($0.stack.item)
    }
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
    if let seat = seat(of: found.who) {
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
    case .sheet, .search:
      true
    default:
      false
    }
  }

  /// Whether it says who's here and what
  /// they have, before anything is done
  /// about it.
  var isMeeting: Bool {
    if case .enter = self {
      return true
    }
    return isInner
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
