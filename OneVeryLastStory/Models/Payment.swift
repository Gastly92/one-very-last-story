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

extension Save {
  /// Takes what was given in `pending` off
  /// what its giver hides, so it can't be
  /// found on them again: only as many as
  /// its getter did gain, less what the
  /// turn took from the giver's sheet
  /// already. No one else's things change.
  mutating func settle(_ pending: Pending) {
    var gains: [Trading] = []
    var uses: [Trading] = []
    for stage in pending.stages {
      for effect in stage.effects {
        let owned = Owned(
          effect: effect,
          place: nil,
          spot: nil
        )
        guard let trade = owned.trading
        else { continue }
        if trade.isGain {
          gains.append(trade)
        } else {
          uses.append(trade)
        }
      }
    }
    for paid in pending.paid {
      guard let seat = seat(of: paid.giver)
      else { continue }
      let gained = gains.claim(
        paid.item,
        of: paid.getter,
        upTo: paid.count
      )
      let taken = uses.claim(
        paid.item,
        of: paid.giver,
        upTo: gained
      )
      self[keyPath: seat].give(
        paid.item, count: gained - taken
      )
    }
  }
}

private extension [Trading] {
  /// How many of `item` are `who`'s here, up
  /// to `most`: each counts once.
  mutating func claim(
    _ item: String,
    of who: String,
    upTo most: Int
  ) -> Int {
    var left = most
    for slot in indices
      where self[slot].item == item.folded
      && self[slot].who
      == who.lowercased() {
      let count = Swift.min(
        left, self[slot].count
      )
      left -= count
      self[slot].count -= count
    }
    return most - left
  }
}

private extension Companion {
  /// Gives up `count` of `item` from what
  /// they hide, as far as they have it.
  mutating func give(
    _ item: String,
    count: Int
  ) {
    var left = count
    for slot in secrets.indices
      where secrets[slot].die == nil
      && secrets[slot].stack.item.folded
      == item.folded {
      let some = min(
        left, secrets[slot].stack.count
      )
      left -= some
      secrets[slot].stack.count -= some
    }
    secrets.removeAll {
      !$0.stack.isCounted
    }
  }
}
