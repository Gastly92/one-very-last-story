/// A thing someone gave of their own accord
/// (since 0.18.1), as the narrator names who
/// (`from` on an `add`). The narrator isn't
/// told what people hide, so it can't take
/// it from them itself.
struct Payment: Codable, Equatable,
  Sendable {
  /// Who gave it, and who got it, blank for
  /// the character.
  let giver: String
  let getter: String
  let item: String
  let count: Int
}

extension ToolEffect {
  /// Who gave what this adds, if it says.
  var payment: Payment? {
    guard kind == "add",
      let item = item?.spoken,
      let amount, amount > 0,
      let giver = from?.filled(
        Companion.nameLength
      )
    else { return nil }
    let getter = who?.filled(
      Companion.nameLength
    )
    return Payment(
      giver: giver,
      getter: getter ?? "",
      item: item,
      count: amount
    )
  }
}

extension Payment {
  /// The gain it came with, as the ledger
  /// looks it up.
  private var gain: Trading? {
    Trading(
      getter, item, count, isGain: true
    )
  }

  /// Whether `effect` is a gain just like
  /// the one it came with.
  func matches(_ effect: Effect) -> Bool {
    let owned = Owned(
      effect: effect, place: nil, spot: nil
    )
    return owned.trading == gain
  }
}

extension Pending {
  /// The turn with `new` stages, as the
  /// review or a correction has them. What
  /// was given stays only if its own gain
  /// surely does: with fewer like it than
  /// there were, no one can tell which went.
  func restaged(_ new: [Stage]) -> Self {
    let old = stages.flatMap(\.effects)
    let now = new.flatMap(\.effects)
    var turn = self
    turn.stages = new
    turn.paid = paid.filter {
      now.filter($0.matches).count
        >= old.filter($0.matches).count
    }
    return turn
  }
}

extension ToolEffect {
  /// `effects` as the tools write them, each
  /// gain with who gave it, if `paid` says.
  static func list(
    _ effects: [Effect],
    _ paid: [Payment]
  ) -> [Self] {
    var left = paid
    return effects.map { effect in
      var tool = Self(effect)
      if let slot = left.firstIndex(
        where: { $0.matches(effect) }
      ) {
        tool.from = left.remove(at: slot)
          .giver
      }
      return tool
    }
  }
}

extension Save {
  /// Takes what was given in a turn (`paid`)
  /// off what its giver hides, so it can't
  /// be found on them again. No one else's
  /// things change, nor what was on their
  /// sheet: a `use` takes that.
  mutating func settle(_ paid: [Payment]) {
    for one in paid {
      if let seat = seat(of: one.giver) {
        self[keyPath: seat].give(
          one.item, count: one.count
        )
      }
    }
  }
}

extension Pending {
  /// What `who` gave so far in the turn.
  /// `nil` if nothing.
  func given(by who: String) -> [Stack]? {
    let all = paid.filter {
      $0.giver.folded == who.folded
    }
    return all.isEmpty ? nil : all.map {
      Stack(item: $0.item, count: $0.count)
    }
  }
}

extension Companion {
  /// The sheet with what they gave (`given`)
  /// taken off what they hide.
  func without(_ given: [Stack]?) -> Self {
    var rest = self
    for stack in given ?? [] {
      rest.give(
        stack.item, count: stack.count
      )
    }
    return rest
  }

  /// Gives up `count` of `item` from what
  /// they hide, as far as they have it: what
  /// they gave, as they hid it.
  @discardableResult
  mutating func give(
    _ item: String,
    count: Int
  ) -> [Secret] {
    var left = count
    var gone: [Secret] = []
    for slot in secrets.indices
      where secrets[slot].die == nil
      && secrets[slot].stack.item.folded
      == item.folded {
      var some = secrets[slot]
      some.stack.count = min(
        left, some.stack.count
      )
      left -= some.stack.count
      secrets[slot].stack.count -=
        some.stack.count
      gone.append(some)
    }
    secrets.removeAll {
      !$0.stack.isCounted
    }
    return gone.filter(\.stack.isCounted)
  }
}
