/// What the narrator asks for about a game.
struct Bid: Equatable, Sendable {
  enum Move: Equatable, Sendable {
    /// Says what's played and for what.
    case set(Table)
    /// Plays it out: the app draws, or the
    /// narrator says who won.
    case settle(Victor?)
    case stop
  }

  let action: String
  let move: Move

  /// What its stage and its roll go by, so a
  /// game can be set and played under one
  /// name.
  var key: String {
    let step = switch move {
    case .set:
      "set"
    case .settle:
      "settle"
    case .stop:
      "stop"
    }
    return "game \(step) \(action)"
  }
}

extension Refused {
  /// A `game` call about `name`, refused
  /// for `why`.
  init(game why: String, _ name: String) {
    self.init(
      note: "`game`: " + why,
      cause: LedgerError.missing(name)
    )
  }
}

extension TurnRunner {
  /// The turn after `bid`, or `nil` if it
  /// was done already.
  func game(
    _ bid: Bid,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    guard !pending.stages.contains(where: {
      $0.action == bid.key
    }) else { return nil }
    switch bid.move {
    case .set(let table):
      return try await setting(
        table,
        bid,
        pending,
        save,
        in: campaign
      )
    case .settle(let winner):
      return try settling(
        winner, bid, pending, save
      )
    case .stop:
      var turn = pending
      turn.stage(.stop, for: bid)
      return turn
    }
  }

  /// The turn with `table` set. Whoever
  /// plays comes in and gets a sheet first,
  /// so they only put in what they have. One
  /// that's set stays as it is: its stakes
  /// and its answer were settled before the
  /// player played.
  private func setting(
    _ table: Table,
    _ bid: Bid,
    _ pending: Pending,
    _ save: Save,
    in campaign: Campaign
  ) async throws -> Pending? {
    try save.applying(pending.effects)
      .checkFree()
    var turn = pending
    var names: [String] = []
    for who in table.others
    where !save.isHero(who) {
      let one = try await meet(
        Errand(
          who: who,
          action: bid.action,
          tool: "`game`"
        ),
        &turn,
        save,
        in: campaign
      )
      if !names.contains(one.name) {
        names.append(one.name)
      }
    }
    return try Self.keeping(
      turn, over: pending, save
    ) {
      var ready = table
      ready.others = names
      ready.since = save.revision
      guard !names.isEmpty else {
        throw Refused(
          game: "someone else has to play",
          table.game
        )
      }
      let staged = try save.applying(
        turn.effects
      )
      ready.stakes = try staged.allowed(
        ready
      )
      var next = turn
      next.stage(.set(ready), for: bid)
      return next
    }
  }

  /// The turn with the game at hand played
  /// out, and what was put in handed over.
  private func settling(
    _ called: Victor?,
    _ bid: Bid,
    _ pending: Pending,
    _ save: Save
  ) throws -> Pending {
    let staged = try save.applying(
      pending.effects
    )
    let table = try staged.ready(on: save)
    var turn = pending
    let drawn = table.isChance
      ? draw(for: table) : nil
    let winner = try drawn.map {
      $0.draw.winner(against: $0.own)
    } ?? table.winner(
      called?.name.map(save.isHero) == true
        ? .hero : called
    )
    let paid = staged.payout(
      of: table, to: winner
    )
    // Nothing is kept of a game the ledger
    // refuses.
    _ = try staged.taking(
      paid, for: "`game`"
    )
    if let drawn {
      turn.rolls.append(
        Roll(
          action: bid.key,
          label: table.game,
          target: 0,
          result: drawn.own,
          after: turn.told.count,
          game: drawn.draw.settling(
            paid, table, to: winner
          )
        )
      )
    }
    turn.stage(
      .over(
        Outcry(
          game: table.game,
          winner: winner,
          isChance: table.isChance
        )
      ),
      for: bid,
      paying: paid
    )
    return turn
  }

  /// A number for each at `table`, no two
  /// alike.
  private func draw(
    for table: Table
  ) -> (own: Int, draw: Draw) {
    var left = Array(Draw.numbers)
    func next() -> Int {
      let slot = cast(left.count)
      return left.remove(at: slot - 1)
    }
    let own = next()
    let lots = table.others.map {
      Draw.Lot(who: $0, number: next())
    }
    return (
      own: own, draw: Draw(others: lots)
    )
  }
}

private extension Draw {
  /// The draw with what the character won of
  /// what was `paid`, or lost.
  func settling(
    _ paid: [Effect],
    _ table: Table,
    to winner: Victor
  ) -> Self {
    var done = self
    done.goods = paid.compactMap {
      switch $0 {
      case let .add(item, count),
        let .use(item, count):
        Stack(item: item, count: count)
      default:
        nil
      }
    }
    done.favors = table.stakes.filter {
      $0.count == nil
        && ($0.who == nil)
          != (winner == .hero)
    }
    .map(\.what)
    return done
  }
}

private extension Pending {
  /// Stages `play`, with what it has change
  /// hands: settled, like a roll's cost.
  mutating func stage(
    _ play: Play,
    for bid: Bid,
    paying paid: [Effect] = []
  ) {
    stages.append(
      Stage(
        action: bid.key,
        effects: [.game(play)] + paid,
        isCost: true
      )
    )
  }
}
