/// The sheet of someone other than the
/// character: a follower or ally traveling
/// with them (`Save.party`), and since
/// 0.11.0 a foe, a stranger or a crowd
/// (`Save.others`). What they carry goes by
/// the same ledger rules as the character's
/// things (`Save.applying`). They have a
/// short list of skills (since 0.8.0), with
/// no pools, and layers (since 0.11.0).
struct Companion: Codable, Equatable,
  Identifiable, Sendable {
  enum CodingKeys: String, CodingKey {
    case name, items, traits
    case layers, count, note, isAway
    case secrets, searched, haunt
  }

  /// The most companions at once, and the
  /// longest name kept, in characters: a
  /// model names them, so they're bounded.
  static let most = 12
  static let nameLength = 80

  let name: String
  var items: [Stack]
  var traits: [Trait] = []
  /// What keeps them in the fight,
  /// outermost first; none until the Keeper
  /// makes their sheet.
  var layers: [Layer] = []
  /// How many they are: a crowd has one
  /// sheet, its layers for all of it.
  var count = 1
  /// Who they are, as the narrator said
  /// when they came in.
  var note = ""
  /// Whether they've left: kept for when
  /// they're met again.
  var isAway = false
  /// What can't be seen on them.
  var secrets: [Secret] = []
  /// How many of a crowd were searched.
  var searched = 0
  /// The key of the place they were left
  /// behind in: they're there when the
  /// character comes back.
  var haunt: String?

  var id: String { name }

  /// What companions match by: the name,
  /// whatever its case.
  var key: String { name.lowercased() }
}

extension Companion {
  /// Reads one saved before 0.8.0 too,
  /// with no skills, or before 0.11.0,
  /// with no layers, or before 0.13.0, with
  /// nothing hidden.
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
    layers = try keys.maybe(.layers) ?? []
    count = try keys.maybe(.count) ?? 1
    note = try keys.maybe(.note) ?? ""
    isAway = try keys.maybe(.isAway)
      ?? false
    secrets = try keys.maybe(.secrets) ?? []
    searched = try keys.maybe(.searched) ?? 0
    haunt = try keys.maybe(.haunt)
  }
}

/// A change to what someone else carries:
/// the character's `add`, `use`, `move`
/// and `detail`, for their things. And to
/// their layers (since 0.11.0).
enum Trade: Codable, Equatable, Sendable {
  case add(item: String, count: Int)
  case use(item: String, count: Int)
  case move(item: String, place: String?)
  case detail(item: String, Detail)
  case heal(Int)
  case layer(Cover)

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
    case .heal(let amount):
      .heal(amount)
    case .layer(let cover):
      .layer(cover)
    }
  }

  /// `effect` for someone else, if it's one
  /// they can have (not lasting harm or a
  /// need).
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
    case .heal(let amount):
      self = .heal(amount)
    case .layer(let cover):
      self = .layer(cover)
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
