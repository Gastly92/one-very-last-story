/// How a pool comes back (since 0.10.0), in
/// the story's words ("at sunrise", "at a
/// shrine to the Moon"), and what the app
/// can see to by itself: with a need met,
/// or by the story's clock. Any other way
/// is for the story to tell.
struct Refill: Codable, Equatable,
  Sendable {
  /// The longest words kept, in characters.
  static let length = 80

  var how: String
  /// The need whose meeting refills it, by
  /// as much of it as was met.
  var need: String?
  /// The minutes between refills, and when
  /// the first comes, by the story's clock
  /// (`Upkeep.clock`).
  var every: Int?
  var first: Int?

  /// As kept: trimmed, without what a model
  /// fills in. `nil` if it says nothing.
  var kept: Self? {
    let words = how.cut(to: Self.length)
    let tie = (need ?? "")
      .cut(to: Need.length)
    let time = (every ?? 0) > 0
      ? every : nil
    guard !words.isEmpty || !tie.isEmpty
      || time != nil
    else { return nil }
    return Self(
      how: words.isEmpty ? tie : words,
      need: tie.isEmpty ? nil : tie,
      every: time,
      first: time.map { _ in
        max(0, first ?? 0)
      }
    )
  }

  /// Whether the need named `name` refills
  /// it. Names match as the ledger's do:
  /// trimmed, in any case.
  func comes(with name: String) -> Bool {
    need?.lowercased()
      == name.cut(to: Need.length)
      .lowercased()
  }

  /// Whether the clock brings it round
  /// after `start`, by `end`.
  func comes(
    after start: Int,
    by end: Int
  ) -> Bool {
    guard let every else {
      return false
    }
    let begin = first ?? 0
    func times(_ time: Int) -> Int {
      time < begin
        ? 0 : (time - begin) / every + 1
    }
    return times(end) > times(start)
  }
}
