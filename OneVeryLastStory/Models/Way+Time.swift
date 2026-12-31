/// How long there is for a way back, as the
/// player sees it.
extension Way {
  var time: String { Self.time(minutes) }

  /// `minutes` in days, or in hours if it's
  /// under two, rounded up.
  static func time(
    _ minutes: Int
  ) -> String {
    let long = minutes >= 2 * Upkeep.day
    let unit = long ? Upkeep.day : 60
    let count = (max(minutes, 1) + unit - 1)
      / unit
    return long
      ? String(localized: "\(count) days")
      : String(localized: "\(count) hours")
  }
}

extension Save {
  /// The way back being tried, and how long
  /// is left for it.
  var search: Search? {
    guard let quest, let way = quest.way,
      let due = quest.due
    else { return nil }
    return Search(
      name: quest.name,
      way: way,
      time: Way.time(due - upkeep.clock)
    )
  }

  /// The character sheet's heading: whom the
  /// player plays, once the app knows.
  var title: String {
    lives.name
      ?? String(localized: "Character")
  }
}

/// A way back being tried, as the character
/// sheet shows it.
struct Search {
  let name: String
  let way: Way
  let time: String
}
