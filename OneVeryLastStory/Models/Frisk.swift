import Foundation

/// A search the narrator asks for: someone
/// goes through what `who` has on them. The
/// app looks it up on their sheet, rolls,
/// and says only what's found.
struct Frisk: Equatable, Sendable {
  /// What a look round the whole place is
  /// asked for with.
  static let around = "here"

  let action: String
  /// Whose things they are; or the spot, if
  /// `isSpot`: with `around`, or the place's
  /// name, all of it.
  let who: String
  var isSpot = false
  /// Who searches, and how.
  let attempt: Request.Try
  /// How hard it is to do unnoticed; `nil`
  /// if no one minds, or no one can stop it.
  var target: Int?
  /// How many of a crowd are searched.
  var members = 1
  var play = 0
}

/// What a roll that was a search found.
struct Sweep: Codable, Equatable, Sendable {
  /// Whose things they are.
  let who: String
  /// The key of the place it's a spot of;
  /// `nil` if it's a person.
  var place: String?
  var found: [Stack] = []
  /// Whether it was open: nothing to do
  /// unnoticed.
  var isOpen = true
  /// What the turn had anyone gain or give
  /// up before it, if anything (`Loot`).
  var prior: [Trading]?
  /// The traps and signs it showed, if any
  /// (since 0.14.0).
  var noticed: [String]?
  /// The trap it set off.
  var sprung: String?

  /// E.g. "brass key, coins ×3".
  var things: String {
    found.map(\.told)
      .joined(separator: ", ")
  }

  /// The line for what it found, as `line`
  /// says it, then the signs; `nil` unless
  /// it showed both.
  func both(
    _ line: (Self) -> String
  ) -> String? {
    guard !found.isEmpty, let signs
    else { return nil }
    var plain = self
    plain.noticed = nil
    let loot = line(plain)
    return String(
      localized: "\(loot). \(signs)"
    )
  }

  /// The signs it showed, a sentence each;
  /// `nil` with none.
  var signs: String? {
    noticed.map {
      $0.map(\.sentence)
        .joined(separator: " ")
    }
  }
}

extension Roll {
  /// A search's line in the story. "Nothing
  /// found" is the same for a poor roll and
  /// for someone with nothing to hide, and
  /// how hard a thing was to find isn't
  /// said.
  func told(_ search: Sweep) -> String {
    let things = search.things
    if let trap = search.sprung {
      return String(localized: """
        \(title): rolled \(sum): set off \
        \(trap)
        """)
    }
    if let both = search.both(told) {
      return both
    }
    if let signs = search.signs {
      return search.isOpen
        ? String(localized: """
          \(title): rolled \(sum). \(signs)
          """)
        : String(localized: """
          \(title): rolled \(sum), needed \
          \(target): unnoticed. \(signs)
          """)
    }
    if search.isOpen {
      return things.isEmpty
        ? String(localized: """
          \(title): rolled \(sum): nothing \
          found
          """)
        : String(localized: """
          \(title): rolled \(sum): found \
          \(things)
          """)
    }
    return things.isEmpty
      ? String(localized: """
        \(title): rolled \(sum), needed \
        \(target): unnoticed, nothing found
        """)
      : String(localized: """
        \(title): rolled \(sum), needed \
        \(target): unnoticed, found \
        \(things)
        """)
  }

  /// A search's line in the dice history.
  func noted(_ search: Sweep) -> String {
    let things = search.things
    if let trap = search.sprung {
      return String(localized: """
        Rolled \(sum): set off \(trap)
        """)
    }
    if let both = search.both(noted) {
      return both
    }
    if let signs = search.signs {
      return search.isOpen
        ? String(localized: """
          Rolled \(sum). \(signs)
          """)
        : String(localized: """
          Rolled \(sum), needed \(target): \
          unnoticed. \(signs)
          """)
    }
    if search.isOpen {
      return things.isEmpty
        ? String(localized: """
          Rolled \(sum): nothing found
          """)
        : String(localized: """
          Rolled \(sum): found \(things)
          """)
    }
    return things.isEmpty
      ? String(localized: """
        Rolled \(sum), needed \(target): \
        unnoticed, nothing found
        """)
      : String(localized: """
        Rolled \(sum), needed \(target): \
        unnoticed, found \(things)
        """)
  }
}

extension Pending {
  /// The turn's first roll that took the
  /// narrator's view of the play: a draw
  /// for a game has none.
  var judging: Roll? {
    rolls.first { $0.game == nil }
  }

  /// The narrator's view of the play: the
  /// one its first roll had, or `view` if
  /// nothing is rolled yet.
  func play(or view: Int) -> Int {
    judging.map { $0.play ?? 0 } ?? view
  }

  /// Throws `Refused` if `searcher` went
  /// through `person` (or a spot of `place`)
  /// in this turn already: no rolling until
  /// it's found. So it does once a trap
  /// went off on them.
  func allow(
    _ person: Companion,
    by searcher: String?,
    in place: String? = nil
  ) throws {
    try spared(searcher)
    let isDone = rolls.contains {
      $0.who == searcher
        && $0.search?.who == person.name
        && $0.search?.place == place
    }
    guard isDone, person.count == 1 else {
      return
    }
    throw Refused(
      note: """
        `search`: \(person.name) was \
        searched this turn: go on from \
        what came of it
        """,
      cause: LedgerError.missing(person.name)
    )
  }

  /// Notes `die`, a search of `members` of
  /// `person`, with what it finds, and what
  /// the turn traded before it.
  mutating func settle(
    _ die: Roll,
    of person: Companion,
    _ members: Int,
    after trades: [Trading]
  ) {
    let gone = given(by: person.name)
    let one = person.without(gone)
    let many = members.held(
      to: 1...one.count
    )
    if die.passed,
      let trap = one.missed(at: die.total) {
      spring(
        trap,
        on: one.name,
        in: die.search?.place,
        by: die
      )
      return
    }
    let seen = die.passed ? one.hidden(
      within: die.total, of: many
    ) : []
    let found = seen.filter { $0.die == nil }
    let traps = seen.filter { $0.die != nil }
      .map(\.stack.item)
    var kept = die
    kept.search?.noticed = traps.isEmpty
      ? nil : traps
    kept.search?.found = found.map(\.stack)
    kept.search?.prior = trades.isEmpty
      ? nil : trades
    rolls.append(kept)
    meet(
      [
        .search(
          Found(
            who: one.name,
            place: die.search?.place,
            items: found.map(\.stack.item),
            members: many,
            traps: traps,
            signs: traps,
            given: gone
          )
        ),
      ],
      for: die.action
    )
  }

  /// The turn with `effects`, which only
  /// say who's here and what's on them,
  /// staged before all it changes: whatever
  /// becomes of its changes, they stand.
  mutating func meet(
    _ effects: [Effect],
    for action: String
  ) {
    stages.insert(
      Stage(
        action: action,
        effects: effects,
        isCost: true
      ),
      at: opening
    )
  }

  /// How many stages come before anything is
  /// done where the character is now: those
  /// up to the last way they went, and those
  /// that say who's there.
  var opening: Int {
    let gone = stages.lastIndex {
      $0.effects.contains(where: \.isGoing)
    }
    let start = gone.map { $0 + 1 } ?? 0
    return start + stages[start...]
      .prefix(while: \.isMeeting)
      .count
  }

  /// What those stages change.
  var arrival: [Effect] {
    stages[..<opening].flatMap(\.effects)
  }
}

private extension Stage {
  var isMeeting: Bool {
    isCost
      && effects.allSatisfy(\.isMeeting)
  }
}

extension TurnRunner {
  /// The turn with `frisk` rolled, and what
  /// it finds known; `nil` if it was rolled
  /// already. Someone who isn't here yet
  /// comes in with it, and someone with no
  /// sheet gets one first: the Keeper isn't
  /// told why. If no answer came, it fails,
  /// and the turn is kept.
  func search(
    _ frisk: Frisk,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    let action = frisk.action
    guard pending.roll(for: action) == nil
    else { return nil }
    guard !frisk.isSpot else {
      return try await comb(
        frisk, pending, save, in: campaign
      )
    }
    let staged = try save.applying(
      pending.effects
    )
    if staged.seat(of: frisk.who) == nil,
      staged.nook(frisk.who) != nil {
      var spot = frisk
      spot.isSpot = true
      return try await comb(
        spot, pending, save, in: campaign
      )
    }
    let backing = try staged.backing(
      frisk.attempt
    )
    var turn = pending
    let one = try await meet(
      Errand(
        who: frisk.who,
        action: action,
        tool: "`search`"
      ),
      &turn,
      save,
      in: campaign
    )
    try pending.allow(one, by: backing.who)
    turn.settle(
      die(frisk, backing, turn, one.name),
      of: one,
      frisk.members,
      after: turn.trades(on: save)
    )
    return turn
  }

  /// The die for `frisk`, of what's called
  /// `name`: a spot, if it's in `place`.
  func die(
    _ frisk: Frisk,
    _ backing: (who: String?, skill: Trait?),
    _ turn: Pending,
    _ name: String,
    in place: String? = nil
  ) -> Roll {
    let play = turn.play(or: frisk.play)
    return Roll(
      action: frisk.action,
      label: frisk.attempt.label,
      target: frisk.target ?? 0,
      result: roll(),
      after: turn.told.count,
      who: backing.who,
      strength: backing.skill?.name,
      bonus: backing.skill?.bonus,
      play: play == 0 ? nil : play,
      search: Sweep(
        who: name,
        place: place,
        isOpen: frisk.target == nil
      )
    )
  }
}
