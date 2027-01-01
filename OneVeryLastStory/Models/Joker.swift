/// Something the Joker does to the world
/// while the player reads (since 0.15.0):
/// it adds to what nobody has seen yet, and
/// never changes what's known.
struct Prank: Equatable, Sendable {
  enum Act: Equatable, Sendable {
    /// Something happens: a light goes out.
    case event
    /// Someone here gets an odd idea.
    case idea(String)
    /// A new way on shows. What's really
    /// there is for the Keeper alone.
    case way(Exit)
    /// Something lies hidden in a spot no
    /// one has gone through.
    case thing(Plant)
  }

  let act: Act
  /// What the character would notice, or
  /// the idea. None for a thing that only a
  /// search turns up.
  var notice = ""
}

/// A thing the Joker hides.
struct Plant: Equatable, Sendable {
  /// The most of one, and the easiest it can
  /// be to find: it's never handed over.
  static let counts = 1...20
  static let targets = 5...25

  let place: String
  let spot: String
  let secret: Secret
}

/// What the Joker did, as the narrator is
/// told it on the next turn.
struct Stir: Codable, Equatable, Sendable {
  /// Who has the idea, if it's one.
  var who: String?
  let what: String
}

/// The Joker's part of a story.
struct Mischief: Codable, Equatable,
  Sendable {
  /// The turns between two times it's asked,
  /// at least, so it doesn't meddle.
  static let rest = 3
  /// The longest words of its that are kept.
  static let length = 300

  /// For the next turn told.
  var stir: Stir?
  /// The save's revision when it was last
  /// asked.
  var last = 0
}

/// What wears the player down, so that the
/// Guardian asks the Joker for help.
enum Trouble: Equatable, Sendable {
  case wasting, late, stuck
}

extension Save {
  /// The turns with nothing gained after
  /// which the player is stuck, and with no
  /// dice after which it's quiet.
  private static let dry = 5
  private static let still = 3

  /// The trouble the character is in.
  var trouble: Trouble? {
    let full = layers.map(\.full)
      .reduce(0, +)
    if health * 4 <= full
      || !conditions.isEmpty
      || needs.contains(where: {
        $0.stage == .critical
      }) {
      return .wasting
    }
    if let quest, let way = quest.way,
      isLate(after: way.minutes / 4) {
      return .late
    }
    if isPressed {
      return .late
    }
    let recent = log.suffix(Self.dry)
    let isStuck = recent.count == Self.dry
      && !recent.flatMap(\.effects)
      .contains(where: \.isProgress)
    return isStuck ? .stuck : nil
  }

  /// What the hidden d20 may come to, at
  /// most, for the Joker to stir after a
  /// turn: more in trouble, or when it's
  /// quiet.
  var odds: Int {
    guard !isOver,
      revision - mischief.last
        >= Mischief.rest
    else { return 0 }
    let isQuiet = log.suffix(Self.still)
      .allSatisfy {
        $0.rolls.isEmpty && $0.hits == nil
      }
    return trouble != nil || isQuiet ? 5 : 2
  }
}

private extension Effect {
  /// Whether it gets the character
  /// anywhere: something, someone or
  /// somewhere new.
  var isProgress: Bool {
    switch self {
    case .add, .ally(_, .add), .join,
      .enter, .soul, .quest(.take),
      .quest(.learn), .quest(.finish):
      true
    case .search(let found):
      !found.items.isEmpty
        || !found.signs.isEmpty
    default:
      isGoing
    }
  }
}

extension Save {
  /// Whether `words` name something hidden,
  /// or a place no one has told of.
  func givesAway(_ words: String) -> Bool {
    let told = self.words
    return hides(words) || world.places
      .filter { !$0.isSeen }
      .map(\.name)
      .contains {
        !told.names($0) && words.names($0)
      }
  }

  /// Whether `words` name a thing that's
  /// hidden.
  func hides(_ words: String) -> Bool {
    let known = world.places
      .filter(\.isSeen).flatMap(\.spots)
    let people = party + others
    let seen = (
      items + (people + known)
        .flatMap(\.items)
    )
    .map(\.item.folded)
    let spots = world.places
      .flatMap(\.spots)
    return (people + spots)
      .flatMap(\.secrets)
      .map(\.stack.item)
      .contains {
        !seen.contains($0.folded)
          && words.names($0)
      }
  }

  /// Why `prank` can't be done to the story
  /// as it stands, if it can't: it would
  /// give something away, or change what's
  /// known.
  func flaw(in prank: Prank) -> String? {
    guard !givesAway(prank.notice) else {
      return "it names what's hidden"
    }
    switch prank.act {
    case .event:
      return prank.notice.isEmpty
        ? "nothing happens" : nil
    case .idea(let who):
      guard let one = person(who),
        !one.isAway, !one.isDown,
        !isFallen(who), !prank.notice.isEmpty
      else { return "no one has the idea" }
      return nil
    case .way(let exit):
      return flaw(in: exit)
    case .thing(let plant):
      return flaw(
        in: plant, noticed: prank.notice
      )
    }
  }

  private func flaw(
    in exit: Exit
  ) -> String? {
    guard let here = world.here,
      here.exits.count < Place.most,
      !here.exits.contains(where: {
        $0.sign.folded == exit.sign.folded
      })
    else { return "no room for a way on" }
    return givesAway(exit.sign)
      ? "the way names what's hidden" : nil
  }

  /// Its sign is told before it's found, by
  /// a careful look, and its note after: the
  /// sign can't name it, and neither can
  /// name anything else that's hidden.
  private func flaw(
    in plant: Plant,
    noticed notice: String
  ) -> String? {
    let item = plant.secret.stack.item
    guard item.folded != Gear.gold.rawValue
    else { return "it gives money" }
    let sign = plant.secret.sign ?? ""
    guard !notice.names(item),
      !sign.names(item)
    else { return "it names what it hides" }
    let note = plant.secret.stack.note ?? ""
    guard !givesAway(sign), !givesAway(note)
    else { return "it names what's hidden" }
    guard let seat = nook(
      plant.spot, in: plant.place
    ),
      self[keyPath: seat].searched == 0
    else { return "no such spot to hide it" }
    let spot = self[keyPath: seat]
    let there = spot.items
      + spot.secrets.map(\.stack)
    return there.contains {
      $0.item.folded == item.folded
    } ? "it's there already" : nil
  }

  /// Does `prank` to the world, if it still
  /// can be.
  mutating func bend(by prank: Prank) {
    guard flaw(in: prank) == nil else {
      return
    }
    var what = prank.notice
    var who: String?
    switch prank.act {
    case .event:
      break
    case .idea(let one):
      who = person(one)?.name
    case .way(let exit):
      world.open(exit)
      what = what.isEmpty ? exit.sign : what
    case .thing(let plant):
      if let seat = nook(
        plant.spot, in: plant.place
      ) {
        self[keyPath: seat].secrets
          .append(plant.secret)
      }
    }
    if !what.isEmpty {
      mischief.stir = Stir(
        who: who, what: what
      )
    }
  }

  /// Once `turn` is told, what the Joker did
  /// is too: the turn's mark keeps that it
  /// had a hand in it.
  mutating func calm(after turn: Pending) {
    let isGust = turn.jest?.isPlayed == true
    if isGust || mischief.stir != nil {
      log[log.count - 1].mark?.joker =
        isGust ? .gust : .stir
    }
    mischief.stir = nil
  }
}

extension World {
  /// Adds `exit` to the place at hand.
  mutating func open(_ exit: Exit) {
    if let slot = spot.flatMap(slot) {
      places[slot].exits.append(exit)
    }
  }
}
