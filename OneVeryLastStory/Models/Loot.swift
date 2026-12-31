/// What becomes, in one turn, of a thing a
/// search found: how many each person
/// gained, and how many they gave up or
/// used.
private struct Loot {
  /// Those it was found on, by key.
  let owners: Set<String>
  /// How many were gained before it was
  /// found, from elsewhere.
  let prior: Int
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
      .adding(prior)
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
}

extension Pending {
  /// Throws `Refused` if the turn, with
  /// `effects`, has someone gain a thing a
  /// search found without as many taken
  /// from whoever had it.
  func check(
    taking effects: [Effect] = []
  ) throws {
    let all = self.effects + effects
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

  /// How many of each thing the turn has
  /// had anyone gain so far.
  var gains: [String: Int] {
    Dictionary(
      effects.compactMap(\.trading)
        .filter { $0.change > 0 }
        .map { ($0.item, $0.change) }
    ) { $0.adding($1) }
  }

  /// What became of `name`, found in one of
  /// `searches`, by `effects`.
  private func loot(
    _ name: String,
    _ searches: [Sweep],
    _ effects: [Effect]
  ) -> Loot {
    let found = searches.filter {
      $0.names.contains(name)
    }
    var loot = Loot(
      owners: Set(
        found.map { $0.who.lowercased() }
      ),
      prior: found.compactMap {
        $0.prior?[name]
      }
      .min() ?? 0
    )
    for trade in effects
      .compactMap(\.trading)
    where trade.item == name {
      if trade.change > 0 {
        loot.gained[trade.who, default: 0]
          .add(trade.change)
      } else {
        loot.spent[trade.who, default: 0]
          .add(-trade.change)
      }
    }
    return loot
  }
}

private extension Sweep {
  /// What it found, folded.
  var names: [String] {
    found.map(\.item.folded)
  }
}

/// Some of a thing given to someone (the
/// character: no name), or taken from them
/// (below 0). Both names are folded.
private struct Trading {
  let who: String
  let item: String
  let change: Int
}

private extension Effect {
  var trading: Trading? {
    switch self {
    case let .add(item, count):
      Self.trading("", item, count)
    case let .use(item, count):
      Self.trading("", item, -count)
    case let .ally(who, .add(item, count)):
      Self.trading(who, item, count)
    case let .ally(who, .use(item, count)):
      Self.trading(who, item, -count)
    default:
      nil
    }
  }

  static func trading(
    _ who: String,
    _ item: String,
    _ change: Int
  ) -> Trading {
    Trading(
      who: who.lowercased(),
      item: item.folded,
      change: change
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
