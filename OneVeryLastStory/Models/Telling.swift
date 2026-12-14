import Observation

/// The narration of the step being played,
/// as the narrator writes it, for the screen
/// to show until the engine saves it with
/// the step. Words never saved with a step
/// are dropped: the step is played again.
@MainActor
@Observable
final class Telling {
  /// What the narrator wrote since its last
  /// saved step.
  private(set) var words = ""

  /// Adds `text` as the narrator writes it.
  func write(_ text: String) {
    words += text
  }

  /// The words written so far, as
  /// paragraphs, cleared once taken.
  func take() -> [String] {
    defer { clear() }
    return words.paragraphs
  }

  /// Drops the words not yet saved.
  func clear() {
    words = ""
  }
}

extension String {
  /// The paragraphs, split at blank lines
  /// and trimmed, leaving out empty ones.
  var paragraphs: [String] {
    components(separatedBy: "\n\n")
      .map {
        $0.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
      }
      .filter { !$0.isEmpty }
  }
}
