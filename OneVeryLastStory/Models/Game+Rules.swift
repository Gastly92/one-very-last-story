/// What the app holds a game to.
extension Table {
  /// Who won, as the narrator `called` it,
  /// by the names here.
  func winner(
    _ called: Victor?
  ) throws -> Victor {
    guard let called else {
      throw Refused(
        game: "say who won, as `winner`",
        game
      )
    }
    guard let who = called.name else {
      return called
    }
    return .other(try player(who))
  }

  /// The name `who` goes by here; throws
  /// `Refused` if they aren't playing.
  func player(
    _ who: String
  ) throws -> String {
    let name = others.first {
      $0.lowercased() == who.lowercased()
    }
    guard let name else {
      throw Refused(
        game: "\(who) isn't playing", who
      )
    }
    return name
  }
}

extension Save {
  /// Throws `Refused` if a game is set.
  func checkFree() throws {
    guard let table = games.table else {
      return
    }
    throw Refused(
      game: """
        \(table.game) is set already, as \
        listed: `settle` it, or `stop` it \
        first
        """,
      table.game
    )
  }

  /// Whether `who` means the character: by
  /// name, if the story has one for the
  /// app, or as the tool calls them.
  func isHero(_ who: String) -> Bool {
    [GameCall.hero, lives.name?.lowercased()]
      .contains(who.lowercased())
  }

  /// What's put in at `table`, each thing
  /// once, as the sheets name it. Throws
  /// `Refused` if someone can't play, has
  /// had enough, or hasn't that much.
  func allowed(
    _ table: Table
  ) throws -> [Stake] {
    for who in table.others {
      guard canPlay(who) else {
        throw Refused(
          game: "\(who) can't play now", who
        )
      }
      guard !games.isDone(
        who, at: upkeep.clock
      ) else {
        throw Refused(
          game: """
            \(who) has had enough of games \
            for now: say so, as they would
            """,
          who
        )
      }
    }
    var kept: [Stake] = []
    for stake in table.stakes {
      let put = try fitting(stake, at: table)
      if let count = put.count,
        let slot = kept.firstIndex(where: {
          $0.who == put.who
            && $0.what == put.what
            && $0.count != nil
        }) {
        kept[slot].count = count
      } else {
        kept.append(put)
      }
    }
    return kept
  }

  /// `stake` by the names on the sheets, if
  /// whoever puts it in has it.
  private func fitting(
    _ stake: Stake,
    at table: Table
  ) throws -> Stake {
    var put = stake
    put.who = try stake.who
      .flatMap { isHero($0) ? nil : $0 }
      .map(table.player)
    guard let count = stake.count else {
      return put
    }
    let held = holding(
      stake.what, of: put.who
    )
    guard let held, held.count >= count
    else {
      let owner = put.who ?? "the character"
      throw Refused(
        game: """
          \(owner) has \(held?.count ?? 0) \
          \(stake.what) to put in
          """,
        stake.what
      )
    }
    return Stake(
      who: put.who,
      what: held.item,
      count: count
    )
  }

  /// The game at hand, if it can be played
  /// now: nobody left, and the player heard
  /// what it's for, and what there is to
  /// guess, before this turn of `save`.
  func ready(on save: Save) throws -> Table {
    guard let table = games.table else {
      throw Refused(
        game: "none is set: `set` it first",
        "game"
      )
    }
    let gone = table.others.first {
      !canPlay($0)
    }
    if let gone {
      throw Refused(
        game: """
          \(gone) can't play now: `stop` it
          """,
        gone
      )
    }
    let isNew = table.since == save.revision
    guard !isNew || table.isHeard else {
      throw Refused(
        game: """
          the player hasn't answered yet: \
          end the turn on what's offered or \
          asked
          """,
        table.game
      )
    }
    return table
  }
}
