/// What death does to the save: who fell,
/// and what the player may do about it. The
/// Scribe's part: it goes by the save, never
/// by a telling.
extension Save {
  /// The one who fell, while the player
  /// hasn't chosen what's next.
  var waiting: Int? {
    lives.fallen.firstIndex {
      $0.stage == .waiting
    }
  }

  /// The way back being tried: one at most.
  var quest: Fallen? {
    lives.fallen.first(where: \.isSought)
  }

  /// What the player can choose from now
  /// that their character died, if they
  /// did.
  var crossroads: Crossroads? {
    waiting.map {
      Crossroads(
        lives.fallen[$0],
        party: party.filter(isHeir),
        others: others.filter(isHeir)
      )
    }
  }

  /// Whether the way back closes within
  /// `minutes`.
  func isLate(after minutes: Int) -> Bool {
    quest.map {
      upkeep.clock + minutes > $0.due ?? 0
    } ?? false
  }

  /// Whether `who` was the player's and is
  /// dead: nothing on their sheet mends.
  func isFallen(_ who: String) -> Bool {
    lives.fallen.contains {
      $0.key == who.lowercased()
        && $0.stage != .back
    }
  }

  /// Whether the player can go on as `one`:
  /// anyone with a sheet of their own still
  /// in the fight, not a crowd.
  private func isHeir(
    _ one: Companion
  ) -> Bool {
    one.count == 1 && !one.isDown
      && !isFallen(one.name)
  }

  mutating func apply(
    _ soul: Soul
  ) throws {
    switch soul {
    case .back(let who):
      try raise(who)
    case .lost(let who):
      lapse(who)
    }
  }

  /// Uses up what the way back takes, while
  /// there's time. They're back once the
  /// turn is saved (`reckon`).
  private mutating func raise(
    _ who: String
  ) throws {
    let slot = lives.fallen.firstIndex {
      $0.isSought
        && $0.key == who.lowercased()
    }
    guard let slot,
      let way = lives.fallen[slot].way,
      !isLate(after: 0)
    else { throw LedgerError.missing(who) }
    for thing in way.things {
      try items.apply(
        .use(
          item: thing.item,
          count: thing.count
        )
      )
    }
    lives.fallen[slot].stage = .returning
  }

  /// The time for `who` ran out: the death
  /// stands. One who walked the way back
  /// themselves has nothing left.
  private mutating func lapse(
    _ who: String
  ) {
    for slot in lives.fallen.indices
    where lives.fallen[slot].isSought
      && lives.fallen[slot].key
        == who.lowercased() {
      let walked = lives.fallen[slot].stage
        == .walking
      lives.fallen[slot].close()
      if walked {
        for layer in layers.indices {
          layers[layer].now = 0
        }
        lives.fallen[slot].stage = .waiting
        settle()
      }
    }
  }

  /// Ends the story if there's nothing to
  /// choose; else it waits for the player.
  private mutating func settle() {
    suggestions = []
    if let slot = waiting,
      crossroads?.isOpen == false {
      lives.fallen[slot].close()
    }
  }

  /// Settles who lives, as the last step of
  /// saving a turn: a death the judge ruled,
  /// then a return, then a way back whose
  /// time ran out. It's shown with the turn.
  mutating func reckon(
    _ ending: Ending,
    after turn: Pending
  ) {
    if let fate = turn.toll?.fate,
      fate.isDead {
      fall(by: fate, as: ending)
    }
    comeHome()
    lives.opening = nil
    guard let quest, isLate(after: 0) else {
      return
    }
    let soul = Soul.lost(quest.name)
    try? apply(soul)
    log[log.count - 1].effects.append(
      .soul(soul)
    )
  }

  /// The player's character dies, as
  /// `ending` tells: the journal says how.
  private mutating func fall(
    by fate: Fate,
    as ending: Ending
  ) {
    // Room for a number (`free`).
    let said = (ending.fallen ?? "")
      .cut(to: Companion.nameLength - 4)
    let title = lives.name ?? free(
      said.isEmpty
        ? String(localized: "The fallen")
        : said
    )
    let how = (
      ending.gist?.brief ?? fate.reason
    )
    .cut(to: Newcomer.noteLength)
    journal = journal.noting([
      Figure(
        name: title, kind: .person, note: how
      ),
    ])
    // A second death on the way back.
    let old = lives.fallen.firstIndex {
      $0.name == title && $0.stage != .back
    }
    let past = old.map {
      lives.fallen.remove(at: $0)
    }
    lives.fallen.append(
      Fallen(
        name: title,
        how: how,
        way: past == nil && quest == nil
          ? fate.way : nil
      )
    )
    settle()
  }

  /// `name`, or with a number if someone has
  /// it.
  private func free(
    _ name: String
  ) -> String {
    var title = name
    var count = 1
    while person(title) != nil
      || isFallen(title) {
      count += 1
      title = "\(name) \(count)"
    }
    return title
  }

  /// Puts whoever was brought back on the
  /// player's sheet again, less what it cost
  /// them. Whoever sought the way travels
  /// with them.
  private mutating func comeHome() {
    let slot = lives.fallen.firstIndex {
      $0.stage == .returning
    }
    guard let slot,
      let way = lives.fallen[slot].way,
      let hero = lives.fallen[slot].hero
    else { return }
    let one = lives.fallen[slot]
    let seeker = lives.name ?? ""
    if seeker != one.name {
      let things = person(one.name)?.items
      party.removeAll { $0.key == one.key }
      others.removeAll { $0.key == one.key }
      stepBack()
      layers = hero.layers
      traits = hero.traits
      pools = hero.pools
      limit = hero.limit
      items = things ?? []
      lives.name = one.name
      for entry in journal.indices {
        // None if they had none: the
        // seeker's bonds aren't theirs.
        journal[entry].bond = one
          .bonds[journal[entry].key]
      }
    }
    upkeep.needs = hero.needs
    conditions = []
    mark(by: way)
    layers.stir()
    lives.fallen[slot].close()
    lives.fallen[slot].stage = .back
    // Whoever sought it may have died of it.
    if isFallen(seeker) {
      for other in lives.fallen.indices
      where !lives.fallen[other].isOver {
        lives.fallen[other].close()
      }
      suggestions = [Self.onward]
    }
  }

  /// The player's character is someone
  /// else's again: with them if there's
  /// room and they live.
  private mutating func stepBack() {
    let one = Companion(
      lives.name ?? "", of: self
    )
    if one.isDown
      || party.count >= Companion.most {
      others.append(one)
    } else {
      party.append(one)
    }
  }

  /// What coming back cost: something of
  /// theirs is weaker for good, and what
  /// stays with them is on their sheet,
  /// under a name no skill of theirs has,
  /// even past the most they can learn. A
  /// dark bargain costs twice as much.
  private mutating func mark(by way: Way) {
    let key = way.weakens.lowercased()
    if let slot = traits.firstIndex(
      where: { $0.name.lowercased() == key }
    ) {
      let bonus = (traits[slot].bonus ?? 0)
        - (way.isDark ? 4 : 2)
      traits[slot].bonus = bonus == 0
        ? nil : bonus.held(to: Trait.bounds)
    } else {
      let slot = layers.slot(
        of: way.weakens
      ) ?? layers.count - 1
      let full = layers[slot].full
      layers[slot].full = max(
        1,
        full - max(
          1, full / (way.isDark ? 2 : 4)
        )
      )
    }
    traits.append(
      Trait(
        name: traits.free(way.mark),
        kind: .passive,
        note: way.how
      )
    )
  }
}
