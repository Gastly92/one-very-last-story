/// `game`'s arguments.
struct GameCall: Codable {
  enum What: String, Codable {
    case set, settle, stop
  }

  struct Put: Codable {
    var who: String?
    var item: String?
    var amount: Int?
    var favor: String?
  }

  private enum CodingKeys: String,
    CodingKey {
    case action, what, game, stakes, chance
    case answer, agreed, winner
    case others = "with"
  }

  /// `winner` for the character, and for no
  /// one.
  static let hero = "player"
  private static let nobody = "nobody"

  let action: String
  let what: What
  var game: String?
  var others: [String]?
  var stakes: [Put]?
  var chance = false
  var answer: String?
  var agreed = false
  var winner: String?
}

extension GameCall {
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    action = try keys.need(.action)
    what = try keys.need(.what)
    game = try keys.maybe(.game)
    others = try keys.maybe(.others)
    stakes = try keys.maybe(.stakes)
    chance = try keys.maybe(.chance) ?? false
    answer = try keys.maybe(.answer)
    agreed = try keys.maybe(.agreed) ?? false
    winner = try keys.maybe(.winner)
  }

  init(_ bid: Bid) {
    action = bid.action
    switch bid.move {
    case .set(let table):
      what = .set
      game = table.game
      others = table.others
      stakes = table.stakes.map(Put.init)
      chance = table.isChance
      answer = table.answer
      agreed = table.isAgreed
    case .settle(let victor):
      what = .settle
      winner = victor.map {
        $0.name ?? ($0 == .hero
          ? Self.hero : Self.nobody)
      }
    case .stop:
      what = .stop
    }
  }

  /// What it asks for, or
  /// `ToolError.invalid`.
  func bid() throws -> Bid {
    let move: Bid.Move = switch what {
    case .set:
      .set(try table())
    case .settle:
      .settle(victor)
    case .stop:
      .stop
    }
    return Bid(action: action, move: move)
  }

  private var victor: Victor? {
    guard let name = winner?.filled(
      Companion.nameLength
    ) else {
      return nil
    }
    return switch name.lowercased() {
    case Self.hero:
      .hero
    case Self.nobody:
      .nobody
    default:
      .other(name)
    }
  }

  /// The game it sets: it needs a name and
  /// someone to play with.
  private func table() throws -> Table {
    let names = (others ?? []).compactMap {
      $0.filled(Companion.nameLength)
    }
    guard let game = game?.filled(
      Companion.nameLength
    ),
      (1...Table.most).contains(names.count)
    else {
      throw ToolError.invalid(
        Tools.Name.game.rawValue
      )
    }
    var made = Table(
      game: game, others: names
    )
    made.stakes = try (stakes ?? [])
      .compactMap { try $0.stake() }
    made.isChance = chance
    // Lots have nothing to guess.
    made.answer = made.isChance
      ? nil : answer?.filled(Table.length)
    made.isAgreed = agreed
    return made
  }
}

private extension GameCall.Put {
  init(_ stake: Stake) {
    who = stake.who
    amount = stake.count
    if stake.count == nil {
      favor = stake.what
    } else {
      item = stake.what
    }
  }

  /// `nil` if it says nothing. A model fills
  /// what it doesn't use with blanks.
  func stake() throws -> Stake? {
    let owner = who?.filled(
      Companion.nameLength
    )
    if let item = item?.filled(
      Companion.nameLength
    ) {
      let count = amount ?? 1
      guard count > 0 else {
        throw ToolError.invalid(
          Tools.Name.game.rawValue
        )
      }
      return Stake(
        who: owner, what: item, count: count
      )
    }
    return favor?.filled(Table.length).map {
      Stake(who: owner, what: $0)
    }
  }
}
