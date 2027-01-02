/// How much is left of something that runs
/// down (since 0.19.0): a layer or a pool,
/// drawn as a bar with its number.
struct Meter: Equatable, Sendable {
  let name: String
  /// E.g. "3 of 4".
  let label: String
  /// What's left, from 0 to 1.
  let share: Double
  /// Whether a third or less is left.
  let isLow: Bool

  init(
    _ name: String,
    _ label: String,
    _ now: Int,
    of full: Int
  ) {
    self.name = name
    self.label = label
    share = full > 0
      ? min(1, Double(now) / Double(full))
      : 0
    isLow = now * 3 <= full
  }
}

extension Layer {
  var meter: Meter {
    Meter(name, label, now, of: full)
  }
}

extension Pool {
  var meter: Meter {
    Meter(name, label, now, of: full)
  }
}
