/// Which of a story's cards (`Card`) came in
/// since the first turn played with the app
/// open (since 0.19.0): each is rolled on
/// the screen once, not again as it scrolls
/// back into view.
@MainActor
final class FreshCards {
  /// How many lines the story had then.
  private var known = Int.max
  private var seen: Set<Int> = []

  /// A turn begins on `save`.
  func begin(_ save: Save?) {
    known = min(
      known, save?.story.count ?? .max
    )
  }

  /// Whether the card of the line `id` is
  /// new and hasn't been shown.
  func isFresh(_ id: Int) -> Bool {
    id >= known && !seen.contains(id)
  }

  /// Notes that it has.
  func show(_ id: Int) {
    seen.insert(id)
  }
}
