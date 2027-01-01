/// Going on after a death: as someone else,
/// or as the fallen on their way back. It
/// makes nothing up: the player gets the
/// sheet that's there.
extension Save {
  /// The suggestion a handover leaves, if
  /// its first turn is dropped.
  static var onward: String {
    String(localized: "Look around")
  }

  /// Does what the player chose, and says
  /// what their next turn is (`nil` if the
  /// story ends).
  mutating func take(
    _ path: Path
  ) throws -> String? {
    guard let slot = waiting,
      let open = crossroads, open.has(path)
    else { throw TurnError.stale }
    var one = lives.fallen.remove(at: slot)
    one.bonds = Dictionary(
      journal.compactMap { entry in
        entry.bond.map { (entry.key, $0) }
      }
    ) { $1 }
    one.due = one.way.map {
      upkeep.clock + $0.minutes
    }
    one.hero = Hero(self)
    switch path {
    case .walk:
      one.stage = .walking
      walk(as: one)
    case .seek:
      one.stage = .sought
    case .follow:
      one.close()
    case .end:
      one.close()
      for other in lives.fallen.indices
      where !lives.fallen[other].isOver {
        lives.fallen[other].close()
      }
    }
    if let heir = path.who
      .flatMap(person) {
      become(heir, after: one)
    }
    lives.fallen.append(one)
    lives.opening = open.message(for: path)
    if lives.opening != nil {
      suggestions = [Self.onward]
    }
    return lives.opening
  }

  /// The fallen on their own way back:
  /// themselves, barely, with nothing the
  /// living need.
  private mutating func walk(
    as one: Fallen
  ) {
    lives.name = one.name
    conditions = []
    upkeep.needs = []
    layers.stir()
  }

  /// The player's character is `heir` now,
  /// with what's on their sheet, hidden
  /// things included (the player's to know
  /// now), and `one`
  /// lies where they fell with their
  /// things. Whoever was with `one` stays
  /// with `heir` only if `heir` was too; if
  /// not, no one looks for a way back any
  /// more.
  private mutating func become(
    _ heir: Companion,
    after one: Fallen
  ) {
    var body = Companion(one.name, of: self)
    body.note = one.how
    if !isAlly(heir.name) {
      others += party
      party = []
      for other in lives.fallen.indices
      where !lives.fallen[other].isOver {
        lives.fallen[other].close()
      }
      plot.forget()
    }
    party.removeAll { $0.key == heir.key }
    others.removeAll { $0.key == heir.key }
    others.append(body)
    if heir.isAway {
      // Where they were left, if the app
      // knows: not here.
      let left = world.spot
      world.spot = heir.haunt
      world.lead = nil
      if world.here != nil {
        leave(left)
      }
    }
    games.table = nil
    lives.name = heir.name
    layers = heir.layers
    items = heir.opened.items
    traits = heir.traits
    pools = []
    limit = nil
    conditions = []
    upkeep.needs = []
    for entry in journal.indices {
      journal[entry].bond = nil
    }
  }
}

extension Companion {
  /// The sheet of `save`'s character as
  /// someone else's, by `name`: no pools, so
  /// no skill draws on one.
  init(_ name: String, of save: Save) {
    self.init(name: name, items: save.items)
    layers = save.layers
    traits = save.traits.map {
      var plain = $0
      plain.pool = nil
      plain.cost = nil
      return plain
    }
  }
}

extension [Layer] {
  /// Barely alive: half of the innermost
  /// layer, and nothing over it.
  mutating func stir() {
    for slot in indices {
      let half = (self[slot].full + 1) / 2
      self[slot].now = slot == count - 1
        ? half : 0
    }
  }
}

extension TurnRunner {
  /// Does what the player chose after a
  /// death, and plays the turn that opens
  /// with it. Whom they go on as gets a
  /// sheet from the Keeper first, if they
  /// have none yet.
  func choose(
    _ path: Path,
    in campaign: Campaign
  ) async throws {
    let save = try read(campaign)
    guard save.pending == nil else {
      throw TurnError.busy
    }
    var next = save
    if let who = path.who,
      save.person(who)?.isMade == false {
      let drawn = try await draw(
        Casting(save, on: save)
      )
      next = try next.applying(
        drawn.made.map(Effect.sheet)
      )
      guard campaign.save == save else {
        throw TurnError.stale
      }
    }
    let message = try next.take(path)
    next.pending = message.map {
      Pending(
        id: newID(),
        start: next.revision,
        message: $0
      )
    }
    try keep(next, in: campaign)
    if message != nil {
      try await resume(campaign)
    }
  }
}

extension Path {
  /// Whom the player goes on as.
  var who: String? {
    switch self {
    case .seek(let who), .follow(let who):
      who
    case .walk, .end:
      nil
    }
  }
}
