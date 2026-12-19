/// A change to the character, as the ledger
/// applies it (see `Save.applying`). Coins
/// are items: gold is `add` or `use` of
/// `gold`. `move` puts an item the
/// character has where the story says
/// (`place`; back in the pack if `nil`);
/// it changes nothing they own.
enum Effect: Codable, Equatable, Sendable {
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case hurt(Int)
  case heal(Int)
  case move(item: String, place: String?)

  init(from decoder: any Decoder) throws {
    self = try Stored(from: decoder).effect
  }

  func encode(
    to encoder: any Encoder
  ) throws {
    try Stored(self).encode(to: encoder)
  }
}

/// An `Effect` as saved, and as saves
/// before 0.5.6 kept gold, which reads as
/// the gold item.
private enum Stored: Codable {
  case gainGold(Int)
  case spendGold(Int)
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case hurt(Int)
  case heal(Int)
  case move(item: String, place: String?)

  init(_ effect: Effect) {
    switch effect {
    case let .add(item, count):
      self = .add(item: item, count: count)
    case let .use(item, count):
      self = .use(item: item, count: count)
    case .hurt(let amount):
      self = .hurt(amount)
    case .heal(let amount):
      self = .heal(amount)
    case let .move(item, place):
      self = .move(item: item, place: place)
    }
  }

  var effect: Effect {
    let gold = Gear.gold.rawValue
    return switch self {
    case .gainGold(let amount):
      .add(item: gold, count: amount)
    case .spendGold(let amount):
      .use(item: gold, count: amount)
    case let .add(item, count):
      .add(item: item, count: count)
    case let .use(item, count):
      .use(item: item, count: count)
    case .hurt(let amount):
      .hurt(amount)
    case .heal(let amount):
      .heal(amount)
    case let .move(item, place):
      .move(item: item, place: place)
    }
  }
}
