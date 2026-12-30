/// A follower or ally travelling with the
/// character, and what they carry: their
/// own things, under the same ledger rules
/// as the character's (`Save.applying`).
/// And what they can do (since 0.8.0): a
/// short list of skills, with no pools.
struct Companion: Codable, Equatable,
  Identifiable, Sendable {
  enum CodingKeys: String, CodingKey {
    case name, items, traits
  }

  /// The most companions at once, and the
  /// longest name kept, in characters: a
  /// model names them, so they're bounded.
  static let most = 12
  static let nameLength = 80

  let name: String
  var items: [Stack]
  var traits: [Trait] = []

  var id: String { name }

  /// What companions match by: the name,
  /// whatever its case.
  var key: String { name.lowercased() }
}

extension Companion {
  /// Reads one saved before 0.8.0 too,
  /// with no skills.
  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    name = try keys.decode(
      String.self, forKey: .name
    )
    items = try keys.decode(
      [Stack].self, forKey: .items
    )
    traits = try keys.decodeIfPresent(
      [Trait].self, forKey: .traits
    ) ?? []
  }
}

/// A change to what a companion carries:
/// the character's `add`, `use`, `move`
/// and `detail`, for someone else's
/// things.
enum Trade: Codable, Equatable, Sendable {
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case move(item: String, place: String?)
  case detail(item: String, Detail)

  /// The same change to the character's
  /// own things.
  var own: Effect {
    switch self {
    case let .add(item, count):
      .add(item: item, count: count)
    case let .use(item, count):
      .use(item: item, count: count)
    case let .move(item, place):
      .move(item: item, place: place)
    case let .detail(item, detail):
      .detail(item: item, detail)
    }
  }

  /// `effect` for a companion's things, if
  /// it's one they can have (not health).
  init?(_ effect: Effect) {
    switch effect {
    case let .add(item, count):
      self = .add(item: item, count: count)
    case let .use(item, count):
      self = .use(item: item, count: count)
    case let .move(item, place):
      self = .move(item: item, place: place)
    case let .detail(item, detail):
      self = .detail(item: item, detail)
    default:
      return nil
    }
  }
}

extension Save {
  /// Where `who` is in the party, by name
  /// in any case.
  func member(_ who: String) -> Int? {
    let key = who.lowercased()
    return party.firstIndex {
      $0.key == key
    }
  }
}

extension Effect {
  /// Whether it only puts one of the
  /// character's things somewhere.
  var isPlacing: Bool {
    if case .move = self {
      return true
    }
    return false
  }

  /// The item a companion gains or uses
  /// by this change, if it's one: half of
  /// a hand-over, perhaps.
  var traded: String? {
    switch self {
    case .ally(_, .add(let item, _)),
      .ally(_, .use(let item, _)):
      item
    default:
      nil
    }
  }
}

extension Save {
  /// How many of `item` the character
  /// has.
  func count(of item: String) -> Int {
    items.first { $0.item == item }?
      .count ?? 0
  }
}
