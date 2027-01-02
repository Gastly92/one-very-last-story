/// Things the character left in places
/// (since 0.18.0): they stay there, and the
/// character screen lists them.
struct Shelf: Equatable, Identifiable,
  Sendable {
  /// The place's name, and its spot's.
  let place: String
  let spot: String
  /// The thing, as many as were left.
  let stack: Stack

  var id: String {
    "\(place)/\(spot)/\(stack.item)"
  }

  /// The thing with the spot as where it is,
  /// for a row; none if it's only in the
  /// place.
  var row: Stack {
    var next = stack
    next.place = place.folded == spot.folded
      ? nil : spot
    return next
  }
}

/// A place with what the character left in
/// it, for the character screen.
struct Store: Equatable, Identifiable,
  Sendable {
  let place: String
  let shelves: [Shelf]

  var id: String { place.folded }
}

extension Place {
  /// What was left here.
  var shelves: [Shelf] {
    spots.flatMap { spot in
      spot.items.compactMap { stack in
        stack.stored.map {
          var left = stack
          left.count = min($0, stack.count)
          return Shelf(
            place: name,
            spot: spot.name,
            stack: left
          )
        }
      }
    }
  }
}

extension Save {
  /// Everything left somewhere, the place
  /// first made first.
  var shelves: [Shelf] {
    world.places.flatMap(\.shelves)
  }

  /// The places that hold any of it.
  var stores: [Store] {
    world.places
      .filter { !$0.shelves.isEmpty }
      .map {
        Store(
          place: $0.name, shelves: $0.shelves
        )
      }
  }

  /// Throws if `who` is the name of a place
  /// or a spot here, and no one's.
  func checkSomeone(
    _ who: String
  ) throws {
    guard person(who) == nil else {
      return
    }
    if nook(who) != nil
      || world.slot(of: who) != nil {
      throw LedgerError.notSomeone(who)
    }
  }

  /// Whether `effects` leave a thing with no
  /// one and in no spot, while the place at
  /// hand isn't made: in it, perhaps.
  func isLeaving(
    _ effects: [Effect]
  ) -> Bool {
    guard world.here == nil else {
      return false
    }
    var coming: [String] = []
    for effect in effects {
      switch effect {
      case .join(let who):
        coming.append(who.folded)
      case .enter(let one):
        coming.append(one.name.folded)
      case let .ally(who, .add):
        if person(who) == nil,
          !coming.contains(who.folded) {
          return true
        }
      default:
        break
      }
    }
    return false
  }

  /// Makes room to leave a thing in `name`,
  /// the place at hand itself: a spot of its
  /// own name.
  mutating func lay(
    down name: String
  ) throws {
    guard let here = world.here,
      here.key == name.folded
    else {
      throw LedgerError.stranger(name)
    }
    world.note(Nook(name: here.name))
  }

  /// Notes what the turn's `effects` left in
  /// spots of the things those with the
  /// character had `before`, with what was
  /// known about each; and gives back what's
  /// known about a thing they took out.
  mutating func stow(
    _ effects: [Effect],
    from before: Self
  ) {
    let moves = before.owned(effects)
    var given: [String: Int] = [:]
    for move in moves
      where move.spot == nil {
      if let (item, count) = before.given(
        by: move.effect
      ) {
        given[item, default: 0] += count
      }
    }
    for move in moves {
      // A thing left in the place itself has
      // made its spot.
      guard let place = move.place,
        case let .ally(who, trade) =
          move.effect,
        let spot = move.spot
          ?? (who.folded == place
            ? place : nil)
      else { continue }
      switch trade {
      case let .add(item, count):
        let left = min(
          count, given[item] ?? 0
        )
        given[item, default: 0] -= left
        shelve(
          item,
          left,
          as: before.known(item),
          in: (spot, place)
        )
      case .use(let item, _):
        recall(
          item,
          as: before.nook(spot, in: place)
            .flatMap {
              before[keyPath: $0].stack(item)
            }
        )
      default:
        break
      }
    }
  }

  /// The thing those with the character gave
  /// up by `effect`, and how many.
  private func given(
    by effect: Effect
  ) -> (item: String, count: Int)? {
    switch effect {
    case let .use(item, count):
      (item: item, count: count)
    case let .ally(who, .use(item, count))
      where isAlly(who):
      (item: item, count: count)
    default:
      nil
    }
  }

  /// `item` as the character has it, or
  /// someone with them.
  private func known(
    _ item: String
  ) -> Stack? {
    items.first { $0.item == item }
      ?? party.lazy
      .compactMap { $0.stack(item) }.first
  }

  private mutating func shelve(
    _ item: String,
    _ count: Int,
    as known: Stack?,
    in spot: (name: String, place: String)
  ) {
    guard count > 0,
      let seat = nook(
        spot.name, in: spot.place
      ),
      let slot = self[keyPath: seat].items
        .firstIndex(where: {
          $0.item == item
        })
    else { return }
    let old = self[keyPath: seat].items[slot]
    var left = old.recalling(known)
    left.stored = min(
      (old.stored ?? 0) + count, old.count
    )
    self[keyPath: seat].items[slot] = left
  }

  /// Notes on the character's `item` what
  /// was `known` about it where it was.
  private mutating func recall(
    _ item: String,
    as known: Stack?
  ) {
    if let slot = items.firstIndex(where: {
      $0.item == item
    }) {
      items[slot] = items[slot]
        .recalling(known)
    }
  }
}

private extension Companion {
  func stack(_ item: String) -> Stack? {
    items.first { $0.item == item }
  }
}

private extension Stack {
  /// The stack with what's `known` about it,
  /// where it says nothing itself.
  func recalling(_ known: Self?) -> Self {
    known.map {
      noting($0.detail).noting(detail)
    } ?? self
  }
}
