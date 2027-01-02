/// A place in the story (since 0.14.0), as
/// the Keeper made it. Its spots (a hearth,
/// a chest, the floor by the door) are
/// sheets like anyone's: what's on them,
/// what's hidden there, and what stands in
/// the way (a lock, a ward) as layers.
struct Place: Codable, Equatable, Sendable {
  /// The most spots, exits and people one
  /// has, and the longest look, in
  /// characters.
  static let most = 8
  static let lookLength = 400

  var name: String
  /// What anyone there would see.
  var look = ""
  var spots: [Companion] = []
  var exits: [Exit] = []
  /// Who's there when the character first
  /// comes in.
  var folk: [Newcomer] = []
  /// Whether what's hidden there is in.
  var isFilled = false
  /// Whether the character has been in.
  var isSeen = false
  /// What's really there, if the Joker said
  /// (since 0.15.0): only the Keeper hears.
  var truth: String?
  /// How far it was on foot, in minutes,
  /// from where the character set out for
  /// it (since 0.16.0), if no way led
  /// there.
  var away: Int?

  /// What places match by, in any case.
  var key: String { name.folded }
}

/// A way out of a place, as it looks from
/// there.
struct Exit: Codable, Equatable, Sendable {
  static let length = 120
  /// The longest way, in minutes: a month's.
  static let longest = 43_200

  /// E.g. "a damp stair going down".
  let sign: String
  /// How long the way takes on foot.
  var minutes = 1
  /// The name of the place behind it, once
  /// there's one.
  var goal: String?
  /// What's really there, if it's the
  /// Joker's (`Place.truth`).
  var truth: String?
}

/// A change to where the character is, and
/// to what's known of places: the app's own,
/// but for `went`, which the narrator's
/// `travel` asks for.
enum Setting: Codable, Equatable, Sendable {
  /// A place made, or filled in. It lies
  /// behind the exit `sign` of `origin`, if
  /// they're given, and takes the place of
  /// the unseen one called `instead`.
  case laid(
    Place,
    behind: Door? = nil,
    instead: String? = nil
  )
  /// The character goes there, which takes
  /// `minutes`; `foot`: what it takes on
  /// foot, if they went faster (since
  /// 0.16.0).
  case went(
    String, minutes: Int, foot: Int? = nil
  )
  /// The character is there already.
  case settled(String)
  /// The character is somewhere the app has
  /// no sheet of, as the story calls it.
  case lost(String)
  /// A spot nobody made, gone through here.
  case spotted(Nook)
}

/// Which exit of which place.
struct Door: Codable, Equatable, Sendable {
  let origin: String
  let sign: String
}

/// A spot the narrator filled in.
struct Nook: Codable, Equatable, Sendable {
  let name: String
  var note = ""

  /// Its sheet: nothing there. `nil` with
  /// no name.
  var sheet: Companion? {
    Newcomer(name: name, note: note).sheet
  }
}

/// Every place made for the story, and where
/// the character is.
struct World: Codable, Equatable, Sendable {
  /// The most kept that the character has
  /// been in, and the most unseen, in the
  /// backrooms and beyond exits.
  static let known = 24
  static let unseen = 20

  /// Oldest first.
  var places: [Place] = []
  /// The key of the place the character is
  /// in, if it's made.
  var spot: String?
  /// Where the story says they are, until
  /// that place is made.
  var lead: String?

  /// The place the character is in.
  var here: Place? {
    spot.flatMap(place)
  }

  func slot(of name: String) -> Int? {
    let key = name.folded
    return places.firstIndex {
      $0.key == key
    }
  }

  func place(_ name: String) -> Place? {
    slot(of: name).map { places[$0] }
  }

  /// The exit from here that `name` means:
  /// its sign, or the place behind it if
  /// the character knows that.
  func exit(_ name: String) -> Exit? {
    let key = name.folded
    return here?.exits.first {
      $0.sign.folded == key
        || $0.goal?.folded == key
        && knows($0.goal)
    }
  }

  /// Whether the character has been in the
  /// place called `name`.
  func knows(_ name: String?) -> Bool {
    name.flatMap(place)?.isSeen == true
  }

  /// The exits from here with nothing made
  /// behind them.
  var bare: [Exit] {
    (here?.exits ?? []).filter {
      $0.goal.flatMap(place) == nil
    }
  }

  /// Places nobody has seen that lie behind
  /// no exit of the place at hand, and that
  /// `story` never named: free to be used
  /// elsewhere.
  func backrooms(
    after story: String
  ) -> [Place] {
    let near = (here?.exits ?? [])
      .compactMap(\.goal?.folded)
    return places.filter {
      !$0.isSeen && !near.contains($0.key)
        && !story.names($0.name)
    }
  }
}

extension World {
  /// Puts `made` in the world. What the
  /// character has seen of a place stays as
  /// it is: only what's hidden comes in, and
  /// never in a spot they went through.
  mutating func lay(
    _ made: Place,
    behind door: Door? = nil,
    instead old: String? = nil
  ) {
    if let old,
      let slot = slot(of: old),
      !places[slot].isSeen {
      places.remove(at: slot)
      unlink(old)
    }
    if let slot = slot(of: made.name) {
      places[slot].fill(from: made)
    } else {
      places.append(made)
    }
    if let door { link(door, to: made.name) }
    forget()
  }

  private mutating func link(
    _ door: Door,
    to name: String
  ) {
    guard let slot = slot(of: door.origin)
    else { return }
    for exit in places[slot].exits.indices
    where places[slot].exits[exit].sign
      .folded == door.sign.folded {
      places[slot].exits[exit].goal = name
      tell(
        places[slot].exits[exit].truth,
        of: name
      )
    }
  }

  /// Keeps the Joker's `truth` with the
  /// place `name`, until it's seen.
  private mutating func tell(
    _ truth: String?,
    of name: String
  ) {
    if let truth, let slot = slot(of: name),
      !places[slot].isSeen {
      places[slot].truth = truth
    }
  }

  /// Leaves every exit to `name` with
  /// nothing behind it.
  private mutating func unlink(
    _ name: String
  ) {
    let key = name.folded
    for slot in places.indices {
      for exit in places[slot].exits.indices
      where places[slot].exits[exit].goal?
        .folded == key {
        places[slot].exits[exit].goal = nil
      }
    }
  }

  /// Puts the character in `name`, `minutes`
  /// from where they were, with a way back.
  mutating func arrive(
    _ name: String,
    _ minutes: Int? = nil
  ) throws {
    guard let slot = slot(of: name) else {
      throw LedgerError.missing(name)
    }
    let origin = here
    places[slot].isSeen = true
    spot = places[slot].key
    lead = nil
    guard let minutes, let origin,
      origin.key != spot,
      !places[slot].exits.contains(where: {
        $0.goal?.folded == origin.key
      })
    else { return }
    places[slot].exits.append(
      Exit(
        sign: origin.name.cut(
          to: Exit.length
        ),
        minutes: minutes,
        goal: origin.name
      )
    )
  }

  /// Leaves the place at hand for one the
  /// story calls `name`: a place it knows,
  /// or one still to be made.
  mutating func lose(_ name: String) {
    if knows(name) {
      try? arrive(name)
    } else {
      spot = nil
      lead = name.cut(
        to: Companion.nameLength
      )
    }
  }

  /// Adds a spot to the place at hand, or
  /// what's new about one that's there.
  mutating func note(_ nook: Nook) {
    guard let slot = spot.flatMap(slot),
      let sheet = nook.sheet
    else { return }
    let known = places[slot].spots
      .firstIndex { $0.key == sheet.key }
    if let known {
      if !sheet.note.isEmpty {
        places[slot].spots[known].note =
          sheet.note
      }
    } else if places[slot].spots.count
      < Place.most * 2 {
      places[slot].spots.append(sheet)
    }
  }

  /// Lets go of the oldest past the most
  /// kept, never the place at hand, nor one
  /// that holds what the character left.
  private mutating func forget() {
    let counts = [
      (isSeen: true, most: Self.known),
      (isSeen: false, most: Self.unseen),
    ]
    for (isSeen, most) in counts {
      let old = places.filter {
        $0.isSeen == isSeen
          && $0.key != spot
          && $0.shelves.isEmpty
      }
      for place in old.dropLast(most) {
        places.removeAll {
          $0.key == place.key
        }
        unlink(place.name)
      }
    }
  }
}

private extension Place {
  /// Takes in what `made` hides, once. Spots
  /// already gone through get nothing new:
  /// what the character found there, or
  /// didn't, stays true.
  mutating func fill(from made: Self) {
    guard made.isFilled, !isFilled else {
      return
    }
    isFilled = true
    // Nothing new to see in a place they've
    // been told of, unless nothing was.
    let isOpen = !isSeen || spots.isEmpty
    for spot in made.spots {
      let slot = spots.firstIndex {
        $0.key == spot.key
      }
      guard let slot else {
        if isOpen {
          spots.append(spot)
        }
        continue
      }
      guard spots[slot].searched == 0 else {
        continue
      }
      let seen = (
        spots[slot].items
          + spots[slot].secrets.map(\.stack)
      ).map(\.item.folded)
      spots[slot].secrets += spot.secrets
        .filter {
          !seen.contains(
            $0.stack.item.folded
          )
        }
    }
  }
}
