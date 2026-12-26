import Foundation

/// How an adventure is told (since 0.6.0):
/// the player picks it with a new
/// adventure and can change it inside
/// one. The narrator is told each turn;
/// an adventure from before has none and
/// is told as the narrator sees fit.
struct Style: Codable, Equatable, Sendable {
  /// How the prose reads.
  enum Tone: String, Codable, CaseIterable,
    Identifiable, Sendable {
    case chaotic, fun, serious, dark

    static let key = "styleTone"
    var id: Self { self }

    var title: String {
      switch self {
      case .chaotic:
        String(localized: "Chaotic")
      case .fun:
        String(localized: "Fun")
      case .serious:
        String(localized: "Serious")
      case .dark:
        String(localized: "Dark")
      }
    }

    /// What the narrator is told.
    var brief: String {
      switch self {
      case .chaotic:
        """
        chaotic (absurd, fast and \
        unpredictable; things go \
        gloriously wrong)
        """
      case .fun:
        """
        fun (light-hearted and playful, \
        with humour)
        """
      case .serious:
        """
        serious (grounded and earnest; \
        the stakes matter)
        """
      case .dark:
        """
        dark (grim and tense; harsh \
        consequences, nothing is safe)
        """
      }
    }
  }

  /// How far the people of the story go
  /// along with the player's ideas.
  enum Will: String, Codable, CaseIterable,
    Identifiable, Sendable {
    case easy, fair, stubborn

    static let key = "styleWill"
    var id: Self { self }

    var title: String {
      switch self {
      case .easy:
        String(localized: "Easygoing")
      case .fair:
        String(localized: "Reasonable")
      case .stubborn:
        String(localized: "Stubborn")
      }
    }

    /// What the narrator is told.
    var brief: String {
      switch self {
      case .easy:
        """
        easygoing (they mostly go along \
        with what the player proposes)
        """
      case .fair:
        """
        balanced (they have wants of \
        their own and need a reason to \
        help)
        """
      case .stubborn:
        """
        stubborn (they hold to their own \
        aims and give way only to real \
        persuasion, leverage or force)
        """
      }
    }
  }

  /// How much the narrator writes a turn.
  enum Length: String, Codable,
    CaseIterable, Identifiable, Sendable {
    case brief, medium, rich

    static let key = "styleLength"
    var id: Self { self }

    var title: String {
      switch self {
      case .brief:
        String(localized: "Brief")
      case .medium:
        String(localized: "Medium")
      case .rich:
        String(localized: "Detailed")
      }
    }

    /// What the narrator is told.
    var brief: String {
      switch self {
      case .brief:
        "brief (two to four sentences)"
      case .medium:
        "standard (a paragraph or two)"
      case .rich:
        """
        rich (three or four vivid \
        paragraphs)
        """
      }
    }
  }

  var tone = Tone.serious
  var will = Will.fair
  var length = Length.medium
}

extension ChatGPT {
  /// What the narrator and the writer are
  /// told of `style`.
  static func manner(
    _ style: Style?
  ) -> String {
    guard let style else {
      return """
        How to tell it: as you see fit.
        """
    }
    return """
      How to tell it, as the player chose \
      (this outranks what you were told \
      above): tone \(style.tone.brief); \
      the people of the story \
      \(style.will.brief); length of a \
      turn \(style.length.brief).
      """
  }
}
