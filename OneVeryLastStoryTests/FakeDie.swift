@testable import OneVeryLastStory

/// Dice with set results, counting rolls.
@MainActor
final class FakeDie {
  private var results: [Int]
  private(set) var rolls = 0

  init(_ results: [Int]) {
    self.results = results
  }

  func roll() -> Int {
    rolls += 1
    return results.isEmpty
      ? 1 : results.removeFirst()
  }

  /// The sides of each harm or defense die
  /// rolled.
  private(set) var sides: [Int] = []

  func cast(_ sides: Int) -> Int {
    self.sides.append(sides)
    return roll()
  }
}
