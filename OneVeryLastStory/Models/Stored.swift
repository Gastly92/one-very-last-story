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
}
