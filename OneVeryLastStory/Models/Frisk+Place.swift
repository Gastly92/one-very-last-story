/// Searching a place: one spot of it, or a
/// look round all of them.
extension TurnRunner {
  /// The turn with `frisk`, of a spot here,
  /// rolled, and what's there known. The
  /// Keeper fills the place in first, if it
  /// hasn't, and isn't told why. A spot it
  /// didn't make has nothing, and is there
  /// from now on. What's in the way must be
  /// dealt with first: anyone can see that.
  func comb(
    _ frisk: Frisk,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    var turn = pending
    let backing = try save.applying(
      turn.effects
    )
    .backing(frisk.attempt)
    try await ground(
      &turn, save, in: campaign
    )
    return try Self.keeping(
      turn, over: pending, save
    ) {
      try comb(frisk, turn, save, backing)
    }
  }

  /// The turn with `frisk`, of a place
  /// that's made: all of it, or one spot.
  private func comb(
    _ frisk: Frisk,
    _ pending: Pending,
    _ save: Save,
    _ backing: (who: String?, skill: Trait?)
  ) throws -> Pending {
    let here = try save.applying(
      pending.arrival
    )
    if let place = here.world.here,
      [place.key, Frisk.around].contains(
        frisk.who.folded
      ) {
      var turn = pending
      try turn.allow(
        Companion(
          name: place.name, items: []
        ),
        by: backing.who,
        isSpot: true
      )
      turn.look(
        round: place,
        die(frisk, backing, turn, place.name)
      )
      return turn
    }
    return try comb(
      spot: frisk, pending, save, backing
    )
  }

  /// The turn with `frisk`, of one spot.
  private func comb(
    spot frisk: Frisk,
    _ pending: Pending,
    _ save: Save,
    _ backing: (who: String?, skill: Trait?)
  ) throws -> Pending {
    var turn = pending
    var here = try save.applying(
      turn.arrival
    )
    if here.nook(frisk.who) == nil {
      turn.meet(
        [
          .place(
            .spotted(Nook(name: frisk.who))
          ),
        ],
        for: frisk.action
      )
      here = try save.applying(turn.arrival)
    }
    let staged = try save.applying(
      turn.effects
    )
    guard let seat = here.nook(frisk.who),
      let now = staged.nook(frisk.who)
    else {
      throw Refused(full: frisk.who)
    }
    try turn.allow(
      staged[keyPath: now],
      by: backing.who,
      isSpot: true
    )
    try staged[keyPath: now].reach()
    let spot = here[keyPath: seat]
    turn.settle(
      die(frisk, backing, turn, spot.name),
      of: spot,
      1,
      after: turn.trades(on: save)
    )
    return turn
  }

  /// Has the Keeper make the place at hand,
  /// or fill it in, if that's still to do:
  /// before anything in it is searched,
  /// opened or taken.
  func ground(
    _ turn: inout Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws {
    let start = try save.applying(
      turn.arrival
    )
    guard let need = start.world.lacking
    else { return }
    let made = try await lay(
      need, &turn, save, in: campaign
    )
    turn.meet(
      made.map(Effect.place), for: "place"
    )
  }

  /// The turn after `work`, which stages
  /// `step`: the place is filled in
  /// first if it touches a spot, and a trap
  /// nobody noticed goes off. One spot at a
  /// time, and none after a trap went off on
  /// the character: each trap that goes off
  /// does its harm.
  func touching(
    _ step: Stage,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign,
    _ work: (Pending) throws -> Pending?
  ) async throws -> Pending? {
    let isDone = pending
      .isStaged(step.action)
      || pending.roll(for: step.action)
        != nil
    let staged = try save.applying(
      pending.effects
    )
    let spots = staged.owned(step.effects)
      .compactMap(\.touched)
    guard !isDone, let name = spots.first
    else {
      return try work(pending)
    }
    guard Set(spots).count == 1 else {
      throw Refused(
        note: """
          `change`: take from or open one \
          spot in each `change`
          """,
        cause: LedgerError.missing(name)
      )
    }
    try pending.spared(nil)
    var turn = pending
    try await ground(
      &turn, save, in: campaign
    )
    return try Self.keeping(
      turn, over: pending, save
    ) {
      var next = turn
      let here = try save.applying(
        turn.arrival
      )
      if let spot = here.nook(name)
        .map({ here[keyPath: $0] }),
        let trap = spot.missed(at: 0) {
        next.spring(
          trap, on: spot.name, by: nil
        )
      }
      return try work(next)
    }
  }

  /// What `work` gives; if the app refuses
  /// it once the Keeper has made the place
  /// in `turn` (it wasn't in `before`), that
  /// turn with the note, so the place stays
  /// as made. The words written with it are
  /// dropped.
  private static func keeping(
    _ turn: Pending,
    over before: Pending,
    _ save: Save,
    _ work: () throws -> Pending?
  ) throws -> Pending? {
    do {
      return try work()
    } catch let refused as Refused {
      guard turn.stages != before.stages
      else { throw refused }
      var kept = turn
      kept.refused.append(refused.note)
      kept.told = save.pending?.told ?? []
      return kept
    }
  }
}

extension World {
  /// What the Keeper still has to do for the
  /// place at hand.
  var lacking: Site.Need? {
    guard let here else {
      return .here
    }
    return here.isFilled
      ? nil : .filling(here)
  }
}

private extension Companion {
  /// Throws `Refused` if something is in the
  /// way of this spot.
  func reach() throws {
    guard let bar = layers.first(where: {
      $0.now > 0
    }) else { return }
    throw Refused(
      note: """
        `search`: \(bar.name) is in the way \
        of \(name): get past it first, with \
        a `roll` if it could fail, then \
        `shed` it with `who`
        """,
      cause: LedgerError.missing(name)
    )
  }
}

private extension Refused {
  init(full name: String) {
    self.init(
      note: """
        `search`: use a spot listed here, \
        not \(name)
        """,
      cause: LedgerError.missing(name)
    )
  }
}

extension Pending {
  /// Throws `Refused` if a trap went off on
  /// `who` in this turn (`nil`: the
  /// character).
  func spared(_ who: String?) throws {
    let trap = sprung.first {
      $0.who == who
    }
    guard let trap else {
      return
    }
    throw Refused(
      note: """
        \(trap.what) went off on \
        \(who ?? "the character"): end the \
        turn on it, and leave any other \
        spot or search for the next one
        """,
      cause: LedgerError.missing(trap.what)
    )
  }

  /// Sets off `trap`, on the spot `name`: it
  /// hits whoever rolled `die`, or the
  /// character, when the turn ends.
  mutating func spring(
    _ trap: Secret,
    on name: String,
    by die: Roll?
  ) {
    var blow = Blow(
      what: trap.stack.name.cut(
        to: Blow.length
      ),
      die: trap.die
    )
    blow.who = die?.who
    sprung.append(blow)
    if var die {
      die.search?.sprung = blow.what
      rolls.append(die)
    }
    meet(
      [
        .search(
          Found(
            who: name,
            isSpot: die?.search?.isSpot
              != false,
            members: die == nil ? 0 : 1,
            traps: [trap.stack.item]
          )
        ),
      ],
      for: die?.action ?? "trap"
    )
  }

  /// Notes `die`, a look round `place`: the
  /// signs it shows, and nothing of what
  /// they're signs of.
  mutating func look(
    round place: Place,
    _ die: Roll
  ) {
    var kept = die
    var noticed: [String] = []
    var met: [Effect] = []
    let spots = die.passed
      ? place.spots : []
    for spot in spots {
      let signs = spot.secrets
        .filter { $0.shows(at: die.total) }
        .compactMap(\.sign)
      if !signs.isEmpty {
        noticed += signs
        met.append(
          .search(
            Found(
              who: spot.name,
              isSpot: true,
              members: 0,
              signs: signs
            )
          )
        )
      }
    }
    kept.search?.noticed = noticed.isEmpty
      ? nil : noticed
    rolls.append(kept)
    if !met.isEmpty {
      meet(met, for: die.action)
    }
  }

  /// The harm the turn ends on, `asked` for
  /// with `finish`: whoever a trap hit is
  /// hit by that alone.
  func landing(
    _ asked: Ending
  ) -> (own: Blow?, others: [Blow]) {
    guard toll == nil else {
      return (own: nil, others: [])
    }
    let trapped = sprung.filter {
      $0.who != nil
    }
    let names = trapped.compactMap {
      $0.who?.lowercased()
    }
    let rest = (asked.strikes ?? []).filter {
      !names.contains(
        $0.who?.lowercased() ?? ""
      )
    }
    return (
      own: judged(
        sprung.first { $0.who == nil }
          ?? asked.blow
      ),
      others: trapped + rest
    )
  }
}
