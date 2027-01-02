/// What becomes, in one turn, of a thing a
/// search found: how many each person
/// gained, and how many they gave up or
/// used.
private struct Loot {
  /// Those it was found on, by key.
  let owners: Set<String>
  var gained: [String: Int] = [:]
  var spent: [String: Int] = [:]

  /// Whether everyone who gained some had it
  /// from whoever it was found on, or from
  /// someone who did.
  var isTaken: Bool {
    let taken = spent.filter {
      owners.contains($0.key)
    }
    let others = gained.filter {
      !owners.contains($0.key)
    }
    // What others gained and passed on.
    let passed = others.map { who, count in
      (
        who: who,
        count: min(count, spent[who] ?? 0)
      )
    }
    let given = taken.values.total
    // No one gets back what they spent.
    let isEach = others.allSatisfy { one in
      one.value <= given.adding(
        passed
          .filter { $0.who != one.key }
          .map(\.count)
          .total
      )
    }
    let most = given.adding(
      passed.map(\.count).total
    )
    return isEach
      && others.values.total <= most
  }

  init(
    _ owners: [String],
    _ trades: [Trading]
  ) {
    self.owners = Set(owners)
    for trade in trades {
      let count = trade.count
      if trade.isGain {
        gained[trade.who, default: 0]
          .add(count)
      } else {
        spent[trade.who, default: 0]
          .add(count)
      }
    }
  }

  /// Leaves out `prior`: what was gained and
  /// given up before it was found has no
  /// part in it.
  func after(_ prior: Self) -> Self {
    var rest = self
    rest.gained = gained.less(prior.gained)
    rest.spent = spent.less(prior.spent)
    return rest
  }
}

extension Pending {
  /// Throws `Refused` if the turn, with
  /// `effects`, has someone gain a thing a
  /// search found without as many taken
  /// from whoever had it.
  func check(
    on save: Save,
    taking effects: [Effect] = []
  ) throws {
    let all = trades(on: save, and: effects)
    let searches = rolls.compactMap(\.search)
    let names = Set(
      searches.flatMap(\.names)
    )
    let loose = names.sorted().first {
      !loot($0, searches, all).isTaken
    }
    if let loose {
      throw Refused(
        note: """
          `change`: \(loose) is still on \
          the one searched: `use` as many \
          from them (`who`) in the same \
          `change`
          """,
        cause: LedgerError.missing(loose)
      )
    }
  }

  /// What the turn, begun on `save`, has had
  /// anyone gain or give up so far, and
  /// then `more`.
  func trades(
    on save: Save,
    and more: [Effect] = []
  ) -> [Trading] {
    // What a game had change hands was the
    // other player's.
    let isWon = stages.flatMap { stage in
      let isGame = stage.effects
        .contains(where: \.isGame)
      return stage.effects.map { _ in
        isGame
      }
    }
    return save.owned(effects + more)
      .enumerated()
      .filter {
        !isWon.indices.contains($0.offset)
          || !isWon[$0.offset]
      }
      .compactMap(\.element.trading)
  }

  /// What became of `name`, found in one of
  /// `searches`, by `trades`: all since
  /// the first search that found it.
  private func loot(
    _ name: String,
    _ searches: [Sweep],
    _ trades: [Trading]
  ) -> Loot {
    let found = searches.filter {
      $0.names.contains(name)
    }
    let owners = found.map {
      Trading.owner($0.who, in: $0.place)
    }
    let prior = found.first?.prior ?? []
    return Loot(owners, trades.of(name))
      .after(Loot(owners, prior.of(name)))
  }
}

private extension Sweep {
  /// What it found, folded.
  var names: [String] {
    found.map(\.item.folded)
  }
}

/// Some of a thing someone (the character:
/// no name) gains, or gives up or uses. Both
/// names are folded; a spot's has its place
/// with it (`owner`).
struct Trading:
  Codable, Equatable, Sendable {
  let who: String
  let item: String
  var count: Int
  let isGain: Bool

  /// `nil` for an amount the ledger refuses
  /// (`Save.positive`).
  init?(
    _ who: String,
    _ item: String,
    _ count: Int,
    isGain: Bool
  ) {
    guard (1...).contains(count) else {
      return nil
    }
    self.who = who.lowercased()
    self.item = item.folded
    self.count = count
    self.isGain = isGain
  }

  /// What `name`, a spot of `place` or a
  /// person, goes by here: no person's name
  /// has a line break.
  static func owner(
    _ name: String,
    in place: String?
  ) -> String {
    let key = name.lowercased()
    return place.map { $0 + "\n" + key }
      ?? key
  }
}

extension Owned {
  /// What the change has someone gain or
  /// give up, if it does.
  var trading: Trading? {
    let owner = spot.map {
      Trading.owner($0, in: place)
    }
    return switch effect {
    case let .add(item, count):
      Trading("", item, count, isGain: true)
    case let .use(item, count):
      Trading("", item, count, isGain: false)
    case let .ally(who, .add(item, count)):
      Trading(
        owner ?? who,
        item,
        count,
        isGain: true
      )
    case let .ally(who, .use(item, count)):
      Trading(
        owner ?? who,
        item,
        count,
        isGain: false
      )
    default:
      nil
    }
  }
}

private extension [Trading] {
  func of(_ name: String) -> [Trading] {
    filter { $0.item == name }
  }
}

private extension [String: Int] {
  /// Each count less that person's in
  /// `other`, and no one left with none.
  func less(_ other: Self) -> Self {
    let rest = map { who, count in
      (who, count - (other[who] ?? 0))
    }
    return Dictionary(
      uniqueKeysWithValues: rest.filter {
        $0.1 > 0
      }
    )
  }
}

private extension Int {
  /// The sum, as large as one can be: a
  /// model's counts are its own.
  func adding(_ other: Int) -> Int {
    let sum = addingReportingOverflow(other)
    return sum.overflow
      ? .max : sum.partialValue
  }

  mutating func add(_ other: Int) {
    self = adding(other)
  }
}

private extension Sequence<Int> {
  var total: Int {
    reduce(0) { $0.adding($1) }
  }
}
