import Foundation

/// One line of the story so far.
/// A row of the story's screen to scroll
/// to: one of the story's lines, or the
/// mark under everything (`StoryEnd`).
/// The story is scrolled by a row's own
/// id, a number: wrapped as `AnyHashable`
/// (0.7.1 to 0.7.7), no row matched and
/// the jump buttons did nothing.
enum Spot: Equatable {
  case line(Int)
  case end

  /// The row's id in the story's list:
  /// lines count from 0, the mark is -1.
  var row: Int {
    switch self {
    case let .line(id):
      id

    case .end:
      -1
    }
  }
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
  /// How a roll, harm or a fall is drawn
  /// (since 0.19.0); `text` says the same.
  var card: Card?
}

/// A roll or harm, with the paragraph it
/// comes before.
private struct Told {
  let place: Int
  let text: String
  let card: Card

  init(
    _ place: Int,
    _ text: String,
    _ card: Card
  ) {
    self.place = place
    self.text = text
    self.card = card
  }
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
    case .afflict(let condition):
      String(localized: """
        \(condition.name) sets in
        """)
    case .relieve(let name):
      String(localized: "\(name) is over")
    case .need(let want):
      String(
        localized: "\(want.name): noted"
      )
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
    case .enter(let newcomer):
      newcomer.name
    case .sheet(let made):
      made.name
    case .search(let found):
      found.who
    case .place(let setting):
      setting.receipt
    case .soul(let soul):
      soul.receipt
    case .quest(let deed):
      deed.receipt
    case .game(let play):
      play.receipt
    case let .ally(who, trade):
      Self.receipt(trade.own.receipt, who)
    case .power(let power):
      power.receipt
    case let .teach(who, power):
      Self.receipt(power.receipt, who)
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
      _ kind: Line.Kind,
      _ card: Card? = nil
    ) {
      lines.append(
        Line(
          id: lines.count,
          text: kind == .narration
            ? text.unmarked : text,
          kind: kind,
          card: card
        )
      )
    }
    for text in intro {
      add(text, .narration)
    }
    // Each roll, and any harm rolled, before
    // the paragraph told after it; any
    // rolled after the last one, at the end.
    func tell(
      _ rolls: [Roll],
      _ hits: [Hit],
      _ text: [String]
    ) {
      let dice = rolls.map {
        Told($0.place, $0.summary, $0.card)
      } + hits.map {
        Told($0.after, $0.summary, $0.card)
      }
      for place in text.indices {
        for die in dice
        where die.place == place {
          add(die.text, .detail, die.card)
        }
        add(text[place], .narration)
      }
      for die in dice
      where die.place >= text.count {
        add(die.text, .detail, die.card)
      }
    }
    for entry in log {
      add(entry.message, .player)
      tell(
        entry.rolls,
        entry.hits ?? [],
        entry.text
      )
      for one in entry.downed ?? [] {
        add(one.summary, .detail, one.card)
      }
      for effect in entry.effects
      where !effect.isNote {
        add(effect.receipt, .detail)
      }
    }
    if let pending {
      add(pending.message, .player)
      tell(
        pending.rolls,
        pending.toll?.hits ?? [],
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

  /// Whether the story has ended, or waits
  /// on what the player chooses after a
  /// death (`crossroads`).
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

  /// Under the story, once it has ended for
  /// good.
  var footer: String? {
    isOver && waiting == nil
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
