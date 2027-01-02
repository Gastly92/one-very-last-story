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
  /// A name without what now and then leaks
  /// into a model's words: from the first
  /// word with an underscore on.
  var spoken: String {
    let words = split(separator: " ")
    let good = words.prefix {
      !$0.contains("_")
    }
    return good.isEmpty
      || good.count == words.count
      ? self : good.joined(separator: " ")
  }

  /// The text with no marks for bold or
  /// italics, which the story doesn't draw.
  var unmarked: String {
    replacing("**", with: "").replacing(
      /\*(\S|\S[^*\n]*\S)\*/
    ) { String($0.output.1) }
  }

  /// The text as a sentence of its own: a
  /// capital first, and a mark to end it.
  var sentence: String {
    let text = trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    guard let last = text.last else {
      return text
    }
    let whole = text.prefix(1).uppercased()
      + text.dropFirst()
    return ".!?…\"”".contains(last)
      ? whole : whole + "."
  }

  /// The paragraphs, split at blank lines
  /// and trimmed, leaving out empty ones
  /// and marks (`unmarked`).
  var paragraphs: [String] {
    unmarked.components(separatedBy: "\n\n")
      .map {
        $0.trimmingCharacters(
          in: .whitespacesAndNewlines
        )
      }
      .filter { !$0.isEmpty }
  }
}
