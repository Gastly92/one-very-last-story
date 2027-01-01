/// Something someone puts in on a game
/// (since 0.17.0).
struct Stake: Codable, Equatable, Sendable {
  /// Whose it is; `nil`: the character's.
  var who: String?
  /// The item, as their sheet has it; or a
  /// favor, in words (a hot meal).
  let what: String
  /// How many; `nil` for a favor, which no
  /// sheet has.
  var count: Int?
}

/// A game someone offered the character, or
/// they offered: lots, cards, riddles. It's
/// set before it's played, so the stake is
/// said first and the player's to leave.
struct Table: Codable, Equatable, Sendable {
  /// The most others at one game.
  static let most = 6
  /// The turns a game can stay unfinished.
  static let long = 10
  /// The longest favor or answer kept.
  static let length = 200

  /// What's played, in the player's
  /// language.
  let game: String
  /// Who plays with the character.
  var others: [String]
  var stakes: [Stake] = []
  /// What there is to guess, settled before
  /// anyone does. No screen shows it.
  var answer: String?
  /// Whether only chance decides: the app
  /// draws.
  var isChance = false
  /// Whether the player had said they'd play
  /// for this when it was set.
  var isAgreed = false
  /// The save's revision when it was set.
  var since = 0

  /// Whether it can be played in the turn
  /// it's set in.
  var isHeard: Bool {
    isAgreed && answer == nil
  }
}

/// Who won a game.
enum Victor: Codable, Equatable, Sendable {
  case hero
  case other(String)
  case nobody

  /// The winner's name; the character has
  /// none.
  var name: String? {
    if case .other(let who) = self {
      return who
    }
    return nil
  }
}

/// How a game came out.
struct Outcry: Codable, Equatable,
  Sendable {
  let game: String
  let winner: Victor
  /// Whether the app drew for it: its roll
  /// tells the story already.
  var isChance = false
}

/// What's done about a game.
enum Play: Codable, Equatable, Sendable {
  case set(Table)
  case over(Outcry)
  case stop

  var receipt: String {
    switch self {
    case .set(let table):
      return String(
        localized: "\(table.game): set up"
      )
    case .stop:
      return String(
        localized: "The game is off"
      )
    case .over(let end):
      let game = end.game
      switch end.winner {
      case .hero:
        return String(
          localized: "\(game): you won"
        )
      case .other(let who):
        return String(
          localized: "\(game): \(who) won"
        )
      case .nobody:
        return String(
          localized: "\(game): no one won"
        )
      }
    }
  }
}

/// The games of a story.
struct Games: Codable, Equatable, Sendable {
  /// One game someone played with the
  /// character.
  struct Bout: Codable, Equatable, Sendable {
    /// Their key.
    let who: String
    /// The clock then.
    let clock: Int
    /// Whether it cost them something.
    let isLoss: Bool
  }

  /// How many games anyone has in them, and
  /// how many they'll lose something on,
  /// within `rest` minutes.
  static let fun = 3
  static let losses = 2
  static let rest = 720

  /// The game at hand.
  var table: Table?
  /// Those of the last `rest` minutes.
  var past: [Bout] = []

  /// Whether `who` has had enough for now.
  func isDone(
    _ who: String,
    at clock: Int
  ) -> Bool {
    let key = who.lowercased()
    let recent = past.filter {
      $0.who == key
        && $0.clock + Self.rest > clock
    }
    return recent.count >= Self.fun
      || recent.filter(\.isLoss).count
        >= Self.losses
  }

  /// Ends the game at hand as `end` says.
  mutating func finish(
    _ end: Outcry,
    at clock: Int
  ) {
    for who in table?.others ?? [] {
      let isStaked = table?.stakes
        .contains { $0.who == who } == true
      let isSafe = end.winner == .nobody
        || end.winner == .other(who)
      past.append(
        Bout(
          who: who.lowercased(),
          clock: clock,
          isLoss: isStaked && !isSafe
        )
      )
    }
    table = nil
  }
}

extension Save {
  mutating func apply(_ play: Play) {
    switch play {
    case .set(let table):
      games.table = table
    case .over(let end):
      games.finish(end, at: upkeep.clock)
    case .stop:
      games.table = nil
    }
  }

  /// Whether `who` can play: here, and in a
  /// state to.
  func canPlay(_ who: String) -> Bool {
    person(who).map {
      !$0.isAway && !$0.isDown
        && !isFallen(who)
    } == true
  }

  /// Lets go of a game that someone left, or
  /// that no one finished, and forgets games
  /// too old to count.
  mutating func tidy() {
    if let table = games.table,
      !table.others.allSatisfy(canPlay)
        || revision - table.since
          >= Table.long {
      games.table = nil
    }
    games.past.removeAll {
      $0.clock + Games.rest <= upkeep.clock
    }
  }

  /// What `who` has under the name of
  /// `item`; the character, with no one
  /// named.
  func holding(
    _ item: String,
    of who: String?
  ) -> Stack? {
    let held = who.map {
      person($0)?.items ?? []
    } ?? items
    return held.first {
      $0.item.folded == item.folded
    }
  }

  /// How many of exactly `item` they have.
  private func count(
    _ item: String,
    of who: String?
  ) -> Int {
    let held = who.map {
      person($0)?.items ?? []
    } ?? items
    return held.first { $0.item == item }?
      .count ?? 0
  }

  /// What changes hands when `winner` takes
  /// what the others put in: what they still
  /// have of it, and no more than the winner
  /// can hold, so the ledger takes it all.
  /// Favors are the story's.
  func payout(
    of table: Table,
    to winner: Victor
  ) -> [Effect] {
    guard winner != .nobody else {
      return []
    }
    var room: [String: Int] = [:]
    return table.stakes.flatMap { stake in
      let item = stake.what
      let left = room[item] ?? .max
        - count(item, of: winner.name)
      let count = [
        stake.count ?? 0,
        count(item, of: stake.who),
        left,
      ]
      .min() ?? 0
      guard count > 0,
        stake.who != winner.name
      else { return [Effect]() }
      room[item] = left - count
      return [
        Effect.use(item: item, count: count)
          .made(by: stake.who),
        Effect.add(item: item, count: count)
          .made(by: winner.name),
      ]
    }
  }
}

private extension Effect {
  /// The same change to `who`'s things; the
  /// character's, with no one named.
  func made(by who: String?) -> Self {
    guard let who, let trade = Trade(self)
    else { return self }
    return .ally(who, trade)
  }
}
