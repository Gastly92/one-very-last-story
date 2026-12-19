extension Save {
  private enum Coins: String, CodingKey {
    case items, gold
  }

  /// A save's items, with older saves'
  /// `gold` on a gold item the narrator
  /// made, or as one, first. If the two
  /// together are too many to count, the
  /// save can't be read (and so is never
  /// written over).
  static func items(
    from decoder: any Decoder
  ) throws -> [Stack] {
    let keys = try decoder.container(
      keyedBy: Coins.self
    )
    var items = try keys.decode(
      [Stack].self, forKey: .items
    )
    let gold = try keys.decodeIfPresent(
      Int.self, forKey: .gold
    ) ?? 0
    let coins = items.firstIndex {
      $0.item == Gear.gold.rawValue
    }
    if let coins {
      let (sum, over) = items[coins].count
        .addingReportingOverflow(gold)
      guard !over else {
        throw DecodingError
          .dataCorruptedError(
            forKey: .gold,
            in: keys,
            debugDescription: "overflow"
          )
      }
      items[coins].count = sum
    } else if gold > 0 {
      items.insert(
        Stack(.gold, count: gold), at: 0
      )
    }
    return items
  }
}
