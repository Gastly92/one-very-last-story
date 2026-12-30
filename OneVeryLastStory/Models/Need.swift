import Foundation

/// Something the character must see to as
/// time passes (since 0.10.0), by the
/// story's own name for it: hunger, sleep,
/// an android's charge. The app keeps the
/// time since it was last met, by the
/// Keeper's minutes, and reads its stage
/// from that; the story says when it's met.
/// The player sees only the stage's word.
struct Need: Codable, Equatable,
  Identifiable, Sendable {
  enum Stage: Int, Codable, Sendable {
    case fine, low, critical

    /// What one that isn't fine takes off a
    /// strength it weighs on.
    var loss: Int {
      self == .critical ? 5 : 2
    }

    /// How much of `full` a pool it weighs
    /// on still holds: a quarter less when
    /// low, half when critical, rounded up.
    func share(of full: Int) -> Int {
      self == .critical
        ? (full + 1) / 2 : (full * 3 + 3) / 4
    }

    /// As the models are told it.
    var title: String {
      switch self {
      case .fine:
        "fine"
      case .low:
        "low"
      case .critical:
        "critical"
      }
    }
  }

  /// The most a character has, and the
  /// longest name or word kept, in
  /// characters.
  static let most = 4
  static let length = 40
  /// The most a need weighs on.
  static let loads = 4
  /// The shortest and longest time one
  /// lasts, in minutes: an hour to a year.
  static let spans = 60...525_600
  /// What meets a need whole: each point is
  /// a twentieth of it.
  static let whole = 20
  /// The time in one turn, in minutes, past
  /// which the character is taken to have
  /// seen to it as they went, and past
  /// which it starts met.
  static let days = 2 * 24 * 60
  static let weeks = 7 * 24 * 60

  let name: String
  /// The minutes until it's low. It's
  /// critical at three times that.
  var lasts: Int
  /// The story's word for each stage.
  var words: [String]
  /// The pools and skills it weighs on.
  var weighs: [String]
  /// The minutes since it was last met.
  var since = 0
  /// The minutes since it last did harm,
  /// once critical.
  var worn = 0

  var id: String { name }

  /// The minutes until it's critical.
  var span: Int { lasts * 3 }

  var stage: Stage {
    if since >= span {
      return .critical
    }
    return since >= lasts ? .low : .fine
  }

  /// What the player sees.
  var word: String {
    words[stage.rawValue]
  }

  /// The harm it does while critical, as a
  /// lasting one is rolled.
  var harm: Condition {
    Condition(
      name: name,
      die: Dice.sizes[0],
      every: lasts,
      ends: "",
      worn: worn
    )
  }

  /// Whether `minutes` in one turn are so
  /// many that the character saw to it on
  /// the way.
  func eases(over minutes: Int) -> Bool {
    minutes >= max(Self.days, span)
  }

  /// Lets `minutes` pass: one stage down at
  /// most, so nothing turns critical
  /// unseen.
  mutating func pass(_ minutes: Int) {
    if eases(over: minutes) {
      since = minutes >= Self.weeks
        ? 0 : min(since, lasts / 2)
    } else {
      let latest = stage == .fine
        ? lasts * 2 : span
      since = min(since + minutes, latest)
    }
    if stage == .fine {
      worn = 0
    }
  }

  /// Meets it by `points` of `whole`.
  mutating func meet(_ points: Int) {
    let part = points.held(
      to: 1...Self.whole
    )
    since = max(
      0, since - span * part / Self.whole
    )
    if stage == .fine {
      worn = 0
    }
  }
}

/// A need as the tools write it: a new one,
/// or a change to the one of its name, which
/// keeps what's left out.
struct Want: Codable, Equatable, Sendable {
  let name: String
  var lasts: Int?
  var fine: String?
  var low: String?
  var critical: String?
  var weighs: [String]?

  /// The need it makes of `old`, trimmed
  /// and held to the bounds; `nil` without
  /// a name, or how long a new one lasts.
  func need(changing old: Need?) -> Need? {
    let title = name.cut(to: Need.length)
    let span = (lasts ?? 0) > 0
      ? lasts?.held(to: Need.spans) : nil
    guard !title.isEmpty,
      let time = span ?? old?.lasts
    else { return nil }
    let kept = old?.words ?? [
      String(localized: "Fine"),
      String(localized: "Low"),
      String(localized: "Critical"),
    ]
    let words = zip(
      [fine, low, critical], kept
    )
    .map { given, plain in
      let short = (given ?? "")
        .cut(to: Need.length)
      return short.isEmpty ? plain : short
    }
    let loads = (weighs ?? [])
      .map { $0.cut(to: Trait.nameLength) }
      .filter { !$0.isEmpty }
      .prefix(Need.loads)
    var need = Need(
      name: old?.name ?? title,
      lasts: time,
      words: words,
      weighs: loads.isEmpty
        ? old?.weighs ?? [] : Array(loads)
    )
    // As far along as it was.
    if let old {
      need.since = old.since * time
        / old.lasts
      need.worn = old.worn
    }
    return need
  }
}

extension [Need] {
  /// Where the one named `name` is, in any
  /// case.
  func slot(of name: String) -> Int? {
    let key = name.cut(to: Need.length)
      .lowercased()
    return firstIndex {
      $0.name.lowercased() == key
    }
  }
}
