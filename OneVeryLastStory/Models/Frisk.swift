import Foundation

/// A search the narrator asks for: someone
/// goes through what `who` has on them. The
/// app looks it up on their sheet, rolls,
/// and says only what's found.
struct Frisk: Equatable, Sendable {
  let action: String
  /// Whose things they are.
  let who: String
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
  var found: [Stack] = []
  /// Whether it was open: nothing to do
  /// unnoticed.
  var isOpen = true

  /// E.g. "brass key, coins ×3".
  var things: String {
    found.map {
      $0.count > 1
        ? "\($0.name) ×\($0.count)"
        : $0.name
    }
    .joined(separator: ", ")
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
  /// The narrator's view of the play: the
  /// one its first roll had, or `view` if
  /// nothing is rolled yet.
  func play(or view: Int) -> Int {
    rolls.first.map { $0.play ?? 0 } ?? view
  }

  /// Throws `Refused` if `searcher` went
  /// through `person` in this turn already:
  /// no rolling until it's found.
  func allow(
    _ person: Companion,
    by searcher: String?
  ) throws {
    let isDone = rolls.contains {
      $0.who == searcher
        && $0.search?.who == person.name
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

  /// Throws `Refused` if `effects` have
  /// someone gain a thing a search found
  /// that's still on whoever had it.
  func check(
    taking effects: [Effect]
  ) throws {
    let found = rolls.compactMap(\.search)
      .flatMap(\.found)
      .map(\.item.folded)
    let used = (self.effects + effects)
      .compactMap(\.given)
    let gained = effects
      .compactMap(\.gained)
      .first {
        found.contains($0.folded)
          && !used.contains($0.folded)
      }
    if let gained {
      throw Refused(
        note: """
          `change`: \(gained) is still on \
          the one searched: `use` it from \
          them (`who`) in the same `change`
          """,
        cause: LedgerError.missing(gained)
      )
    }
  }

  /// Notes `die`, a search of `members` of
  /// `one`, with what it finds.
  mutating func settle(
    _ die: Roll,
    of one: Companion,
    _ members: Int
  ) {
    let many = members.held(
      to: 1...one.count
    )
    let found = die.passed ? one.hidden(
      within: die.total, of: many
    ) : []
    var kept = die
    kept.search?.found = found.map(\.stack)
    rolls.append(kept)
    meet(
      [
        .search(
          Found(
            who: one.name,
            items: found.map(\.stack.item),
            members: many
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
    let slot = stages.prefix(
      while: \.isMeeting
    )
    .count
    stages.insert(
      Stage(
        action: action,
        effects: effects,
        isCost: true
      ),
      at: slot
    )
  }
}

private extension Stage {
  var isMeeting: Bool {
    isCost
      && effects.allSatisfy(\.isMeeting)
  }
}

private extension Effect {
  /// The thing someone gains by it.
  var gained: String? {
    switch self {
    case let .add(item, _),
      let .ally(_, .add(item, _)):
      item
    default:
      nil
    }
  }

  /// The thing someone else gives up by it,
  /// folded.
  var given: String? {
    if case let .ally(_, .use(item, _))
      = self {
      return item.folded
    }
    return nil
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
    let staged = try save.applying(
      pending.effects
    )
    let backing = try staged.backing(
      frisk.attempt
    )
    var turn = pending
    let one = try await meet(
      frisk, &turn, save, in: campaign
    )
    try pending.allow(one, by: backing.who)
    let play = pending.play(or: frisk.play)
    let isOpen = frisk.target == nil
    let die = Roll(
      action: action,
      label: frisk.attempt.label,
      target: frisk.target ?? 0,
      result: roll(),
      after: turn.told.count,
      who: backing.who,
      strength: backing.skill?.name,
      bonus: backing.skill?.bonus,
      play: play == 0 ? nil : play,
      search: Sweep(
        who: one.name, isOpen: isOpen
      )
    )
    turn.settle(
      die, of: one, frisk.members
    )
    return turn
  }

  /// Whom `frisk` is of, on their sheet as
  /// `turn` begins; brought in, and their
  /// sheet made, if that's still to do.
  private func meet(
    _ frisk: Frisk,
    _ turn: inout Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Companion {
    let staged = try save.applying(
      turn.effects
    )
    let known = staged.person(frisk.who)
    var met: [Effect] = []
    if save.person(frisk.who)?.isAway
      != false {
      met = [
        .enter(
          Newcomer(
            name: known?.name ?? frisk.who,
            count: known?.count ?? 1,
            note: known?.note ?? ""
          )
        ),
      ]
    }
    let start = try save.applying(
      turn.effects.filter(\.isMeeting)
    )
    let here = try start.taking(
      met, for: "`search`"
    )
    let seat = try here.seated(frisk.who)
    var one = here[keyPath: seat]
    if !one.isMade {
      let began = now()
      let casting = Casting(
        save: save, people: [one]
      )
      let drawn = try await draw(casting)
      guard campaign.save == save else {
        throw TurnError.stale
      }
      turn.waited.reviewing += since(began)
      turn.refused += drawn.notes
      for made in drawn.made {
        one.fill(from: made)
        met.append(.sheet(made))
      }
    }
    if !met.isEmpty {
      turn.meet(met, for: frisk.action)
    }
    _ = try save.taking(
      turn.effects, for: "`search`"
    )
    return one
  }
}
