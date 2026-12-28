import Foundation

/// One line of the story so far.
/// A row of the story's screen to scroll
/// to: one of the story's lines, by its
/// number, or a suggestion, by its text.
/// The story is scrolled by the row's own
/// id, a number or a text: wrapped as
/// `AnyHashable` (0.7.1 to 0.7.7), no row
/// matched and the jump buttons did
/// nothing.
enum Spot: Equatable {
  case line(Int)
  case idea(String)
}

struct Line: Identifiable, Equatable {
  enum Kind {
    /// What happened.
    case narration
    /// What the player did.
    case player
    /// A roll or a change, in small print.
    case detail
  }

  let id: Int
  let text: String
  let kind: Kind
}

extension [Line] {
  /// The player's line before the line
  /// `id` (their last, with no `id`), if
  /// there is one.
  func turn(before id: Int?) -> Int? {
    let end = id ?? count
    return last {
      $0.kind == .player && $0.id < end
    }?.id
  }

  /// Where the up button goes from the
  /// line `id`: the player's line before
  /// it, or the story's first line when
  /// there's none.
  func above(_ id: Int?) -> Int {
    turn(before: id) ?? 0
  }

  /// The row at the very bottom of the
  /// story's screen: `idea`, the last
  /// suggestion shown, or the latest line
  /// with none.
  func bottom(
    _ idea: String?
  ) -> Spot {
    idea.map(Spot.idea) ?? .line(count - 1)
  }
}

/// A roll for the dice history.
struct RollRow: Identifiable, Equatable {
  let turn: Int
  let roll: Roll

  var id: String { "\(turn)-\(roll.action)" }

  /// E.g. "Turn 1: Pick the lock".
  var title: String {
    let label = roll.label
    return String(
      localized: "Turn \(turn): \(label)"
    )
  }

  /// E.g. "Rolled 14, needed 10: success".
  var detail: String {
    let result = roll.result
    let target = roll.target
    return roll.passed
      ? String(localized: """
        Rolled \(result), needed \(target): \
        success
        """)
      : String(localized: """
        Rolled \(result), needed \(target): \
        failure
        """)
  }
}

extension Roll {
  /// Where it goes in its turn's story:
  /// before paragraph `place`.
  var place: Int { after ?? 0 }

  /// E.g. "Pick the lock: rolled 14, needed
  /// 10: success".
  var summary: String {
    passed
      ? String(localized: """
        \(label): rolled \(result), needed \
        \(target): success
        """)
      : String(localized: """
        \(label): rolled \(result), needed \
        \(target): failure
        """)
  }
}

extension Effect {
  /// What the change did, e.g. "Rope +1".
  var receipt: String {
    switch self {
    case let .add(item, count):
      String(
        localized: """
          \(Stack.name(of: item)) +\(count)
          """
      )
    case let .use(item, count):
      String(
        localized: """
          \(Stack.name(of: item)) −\(count)
          """
      )
    case .hurt(let amount):
      String(localized: "Harm \(amount)")
    case .heal(let amount):
      String(localized: "Mended \(amount)")
    case .layer(let cover):
      cover.receipt
    case let .move(item, place?):
      String(
        localized: """
          \(Stack.name(of: item)): \(place)
          """
      )
    case .move(let item, nil):
      String(
        localized: """
          \(Stack.name(of: item)) put away
          """
      )
    case .join(let who):
      String(localized: "\(who) joined you")
    case .leave(let who):
      String(localized: "\(who) left")
    case let .ally(who, trade):
      Self.receipt(trade.own.receipt, who)
    case .power(let power):
      power.receipt
    case .detail(let item, _):
      String(
        localized: """
          \(Stack.name(of: item)): noted
          """
      )
    case .limit(let most):
      String(
        localized: """
          Can carry \(most.shown)
          """
      )
    }
  }

  /// A companion's change, e.g. "Rope +1
  /// (Bram)".
  private static func receipt(
    _ change: String,
    _ who: String
  ) -> String {
    String(localized: "\(change) (\(who))")
  }
}

extension Save {
  /// The recap: the opening, then each turn
  /// (what the player did, what happened
  /// with its rolls in the order they came,
  /// and what changed), then the
  /// unfinished turn so far (its draft, or
  /// the words told).
  var story: [Line] {
    var lines: [Line] = []
    func add(
      _ text: String,
      _ kind: Line.Kind
    ) {
      lines.append(
        Line(
          id: lines.count,
          text: text,
          kind: kind
        )
      )
    }
    for text in intro {
      add(text, .narration)
    }
    // Each roll before the paragraph told
    // after it; any rolled after the last
    // one, at the end.
    func tell(
      _ rolls: [Roll],
      _ text: [String]
    ) {
      for place in text.indices {
        for roll in rolls
        where roll.place == place {
          add(roll.summary, .detail)
        }
        add(text[place], .narration)
      }
      for roll in rolls
      where roll.place >= text.count {
        add(roll.summary, .detail)
      }
    }
    for entry in log {
      add(entry.message, .player)
      tell(entry.rolls, entry.text)
      for effect in entry.effects
      where !effect.isNote {
        add(effect.receipt, .detail)
      }
    }
    if let pending {
      add(pending.message, .player)
      tell(
        pending.rolls,
        pending.draft?.text ?? pending.told
      )
    }
    return lines
  }

  /// The recap, ending with the `words` the
  /// narrator is writing now.
  func story(
    writing words: String
  ) -> [Line] {
    var lines = story
    for text in words.paragraphs {
      lines.append(
        Line(
          id: lines.count,
          text: text,
          kind: .narration
        )
      )
    }
    return lines
  }

  /// Every d20 rolled, newest first.
  var rolls: [RollRow] {
    var turns = log.map(\.rolls)
    if let pending {
      turns.append(pending.rolls)
    }
    var rows: [RollRow] = []
    for (index, list) in turns.enumerated() {
      for roll in list {
        rows.insert(
          RollRow(
            turn: index + 1, roll: roll
          ),
          at: 0
        )
      }
    }
    return rows
  }

  /// Whether the story has ended.
  var isOver: Bool { suggestions.isEmpty }

  /// Whether `draft` can be sent: as a turn,
  /// or as the answer to a question.
  func canSend(_ draft: String) -> Bool {
    let text = draft.trimmingCharacters(
      in: .whitespacesAndNewlines
    )
    let open = pending == nil && !isOver
    let asked = pending?.question != nil
    return (open || asked) && !text.isEmpty
  }

  /// How many dice were rolled.
  var rollSummary: String {
    let count = rolls.count
    return rolls.isEmpty
      ? String(localized: "No rolls yet.")
      : String(localized: "\(count) rolls")
  }

  /// Under the story, once it has ended.
  var footer: String? {
    isOver
      ? String(localized: """
        This story has ended. Tap + in \
        the list to start a new one.
        """)
      : nil
  }
}

/// How many suggested actions to show
/// (Settings): none, or up to four.
enum Suggestions {
  /// UserDefaults key.
  static let key = "suggestions"
  static let standard = 3
  static let most = 4

  /// The first `count` of `all`.
  static func shown(
    _ all: [String],
    count: Int
  ) -> [String] {
    let kept = min(max(count, 0), most)
    return Array(all.prefix(kept))
  }
}
