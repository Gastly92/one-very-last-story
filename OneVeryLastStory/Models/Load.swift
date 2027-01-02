import Foundation

/// What's known about an item beyond its
/// name: the narrator's note on it (what
/// it is, what it can do), what one of it
/// weighs, and how much more the
/// character can carry with it (a pack, a
/// bag of holding). A change gives only
/// what it sets; the rest stays.
struct Detail: Codable, Equatable,
  Sendable {
  /// The longest note kept, in
  /// characters, and the most a weight or
  /// a limit may be: a model sets them,
  /// so they're bounded.
  static let noteLength = 200
  static let most = 100_000.0

  var note: String?
  var weight: Double?
  var holds: Double?

  /// Whether it sets nothing.
  var isEmpty: Bool {
    note == nil && weight == nil
      && holds == nil
  }

  /// The details as kept: the note
  /// trimmed and cut, numbers from zero to
  /// `most`, in hundredths. What's blank
  /// or out of range is left out.
  var kept: Self {
    let text = note?.cut(to: Self.noteLength)
    return Self(
      note: text?.isEmpty == false
        ? text : nil,
      weight: weight.flatMap(Self.sized),
      holds: holds.flatMap(Self.sized)
    )
  }

  /// `value`, to the hundredth, if it's
  /// from zero to `most`.
  static func sized(
    _ value: Double
  ) -> Double? {
    (0...most).contains(value)
      ? value.hundredths / 100 : nil
  }
}

extension Double {
  /// How many hundredths it is, rounded:
  /// weights are added, compared, shown
  /// and sent as whole hundredths, so
  /// 0.1 and 0.2 make exactly 0.3.
  var hundredths: Double {
    (self * 100).rounded()
  }

  /// The number for a prompt: plain
  /// digits, two decimals at most.
  var plain: String {
    formatted(
      .number
        .precision(.fractionLength(0...2))
        .grouping(.never)
        .locale(
          Locale(identifier: "en_US_POSIX")
        )
    )
  }

  /// The number to show: two decimals at
  /// most, as prompts have it.
  var shown: String {
    formatted(
      .number
        .precision(.fractionLength(0...2))
    )
  }
}

/// Something in an item's small print, and
/// the symbol before it.
struct StackFact: Equatable {
  let text: String
  let symbol: String
}

extension Stack {
  /// The item's details.
  var detail: Detail {
    Detail(
      note: note,
      weight: weight,
      holds: holds
    )
  }

  /// What all of it weighs, in
  /// hundredths.
  var heaviness: Double {
    (weight ?? 0).hundredths * Double(count)
  }

  /// How much more the character can
  /// carry with all of it, in hundredths.
  var capacity: Double {
    (holds ?? 0).hundredths * Double(count)
  }

  /// What all of it weighs.
  var load: Double { heaviness / 100 }

  /// How much more the character can
  /// carry with all of it.
  var room: Double { capacity / 100 }

  /// E.g. "Weighs 4", if its weight is
  /// known.
  var heft: String? {
    guard weight != nil else {
      return nil
    }
    let text = load.shown
    return String(
      localized: "Weighs \(text)"
    )
  }

  /// E.g. "Carries 20 more", if it lets
  /// the character carry more.
  var bonus: String? {
    guard room > 0 else {
      return nil
    }
    let text = room.shown
    return String(
      localized: "Carries \(text) more"
    )
  }

  /// The small print under its name.
  var facts: [StackFact] {
    [
      (place, "hand.point.right"),
      (heft, "scalemass"),
      (bonus, "bag"),
    ]
    .compactMap { text, symbol in
      text.map {
        StackFact(text: $0, symbol: symbol)
      }
    }
  }

  /// The stack with `detail` set: only
  /// what it gives.
  func noting(_ detail: Detail) -> Self {
    var next = self
    next.note = detail.note ?? note
    next.weight = detail.weight ?? weight
    next.holds = detail.holds ?? holds
    return next
  }

  /// The stack as kept from a model's
  /// list: its name without stray words,
  /// its details trimmed and bounded.
  var tidy: Self {
    var next = self
    next.item = item.spoken
    let safe = detail.kept
    next.note = safe.note
    next.weight = safe.weight
    next.holds = safe.holds
    return next
  }
}

extension Save {
  /// What everything the character has
  /// weighs. Companions carry their own.
  var load: Double {
    items.map(\.heaviness).reduce(0, +) / 100
  }

  /// How much the character can carry:
  /// their own limit and what their
  /// things add. `nil`: no limit (a save
  /// from before 0.5.14).
  var room: Double? {
    limit.map {
      let held = items.map(\.capacity)
        .reduce($0.hundredths, +)
      return held / 100
    }
  }

  /// Whether they carry more than they
  /// can: the ledger still counts it all,
  /// and the narrator makes it matter.
  var isEncumbered: Bool {
    room.map { load > $0 } ?? false
  }

  /// How much of what they can carry they
  /// do, from 0 to 1 (over it, still 1);
  /// with no strength at all, anything is
  /// all of it.
  var burden: Double {
    guard let room, room > 0 else {
      return load > 0 ? 1 : 0
    }
    return min(load / room, 1)
  }

  /// What the load is called, and whether
  /// it's too much.
  var loadTitle: String {
    isEncumbered
      ? String(localized: "Encumbered")
      : String(localized: "Load")
  }

  /// E.g. "12 of 30", or "34 of 30:
  /// encumbered"; `nil` with no limit.
  var loadLabel: String? {
    guard let room else {
      return nil
    }
    let now = load.shown
    let most = room.shown
    return isEncumbered
      ? String(
        localized: """
          \(now) of \(most): encumbered
          """
      )
      : String(
        localized: "\(now) of \(most)"
      )
  }

  /// Sets the most the character can
  /// carry by themselves: from nothing
  /// (too hurt to carry) to `Detail.most`,
  /// whatever was asked.
  mutating func cap(_ value: Double) {
    let bounded = min(
      max(value, 0), Detail.most
    )
    limit = Detail.sized(bounded)
  }
}

extension Effect {
  /// Whether it only notes an item's
  /// details, a need, or someone who came
  /// in or whose sheet was made, or adds to
  /// what's known of a quest, or sets a game
  /// or calls it off (a draw has its roll's
  /// line): the story shows no receipt for
  /// it.
  var isNote: Bool {
    switch self {
    case .detail, .need, .enter, .sheet,
      .search, .ally(_, .detail),
      .quest(.learn), .game(.set),
      .game(.stop):
      true
    case .game(.over(let end)):
      end.isChance
    case .place:
      !isGoing
    default:
      false
    }
  }
}
