/// Some of one kind of item, and where it
/// is.
struct Stack: Codable, Equatable,
  Identifiable, Sendable {
  private enum CodingKeys: String,
    CodingKey {
    case item, count, place
    case note, weight, holds, stored
    /// 0.2.0's name for `item`.
    case gear
  }

  /// A `Gear` raw value, or the narrator's
  /// own name for the item.
  var item: String
  var count: Int
  /// Where it is, as the story tells it,
  /// if it's out of the pack: "in your
  /// hand", "sheathed at your hip",
  /// "balanced on your head". `nil`: in
  /// the pack.
  var place: String?
  /// What's known about it (`Detail`).
  var note: String?
  var weight: Double?
  var holds: Double?
  /// How many of them the character, or
  /// someone with them, left in this spot
  /// (since 0.18.0; `nil`: none).
  var stored: Int?

  var id: String { item }

  /// The most of one item a model's list
  /// (a starting kit) may hold: counts
  /// from 1 to this are kept.
  static let most = 999_999

  /// Whether a model's list may hold this
  /// many: at least one, at most `most`.
  var isCounted: Bool {
    (1...Self.most).contains(count)
  }

  /// The item's name to show.
  var name: String { Self.name(of: item) }

  init(
    item: String,
    count: Int,
    place: String? = nil
  ) {
    self.item = item
    self.count = count
    self.place = place
  }

  init(
    _ gear: Gear,
    count: Int,
    place: String? = nil
  ) {
    self.init(
      item: gear.rawValue,
      count: count,
      place: place
    )
  }

  init(from decoder: any Decoder) throws {
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    let named = try keys.decodeIfPresent(
      String.self, forKey: .item
    )
    item = try named ?? keys.decode(
      String.self, forKey: .gear
    )
    count = try keys.decode(
      Int.self, forKey: .count
    )
    place = try keys.decodeIfPresent(
      String.self, forKey: .place
    )
    note = try keys.decodeIfPresent(
      String.self, forKey: .note
    )
    weight = try keys.decodeIfPresent(
      Double.self, forKey: .weight
    )
    holds = try keys.decodeIfPresent(
      Double.self, forKey: .holds
    )
    stored = try keys.maybe(.stored)
  }

  func encode(
    to encoder: any Encoder
  ) throws {
    var keys = encoder.container(
      keyedBy: CodingKeys.self
    )
    try keys.encode(item, forKey: .item)
    try keys.encode(count, forKey: .count)
    try keys.encodeIfPresent(
      place, forKey: .place
    )
    try keys.encodeIfPresent(
      note, forKey: .note
    )
    try keys.encodeIfPresent(
      weight, forKey: .weight
    )
    try keys.encodeIfPresent(
      holds, forKey: .holds
    )
    try keys.encodeIfPresent(
      stored, forKey: .stored
    )
  }

  /// `item`'s name: the gear's, translated,
  /// or the narrator's as it wrote it.
  static func name(
    of item: String
  ) -> String {
    Gear(rawValue: item)?.name ?? item
  }
}
