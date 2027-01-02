import Foundation

/// A d20 rolled for one person's part in an
/// action, saved before anyone sees it,
/// with what the app adds to it: the
/// strength it leans on and the narrator's
/// view of the play.
struct Roll: Codable, Equatable, Sendable {
  /// How far the narrator's view of the
  /// play moves a roll, either way.
  static let plays = -5...5

  /// The action it settles, unique within
  /// its turn (but for the others who
  /// tried the same thing).
  let action: String
  let label: String
  let target: Int
  let result: Int
  /// How many paragraphs of the turn's
  /// narration were told before it, so the
  /// story keeps its place. `nil` before
  /// 0.5.0: those rolls come first.
  var after: Int?
  /// Whose it is (since 0.8.0); `nil`: the
  /// character's.
  var who: String?
  /// The skill it leaned on, and its
  /// number then (since 0.8.0).
  var strength: String?
  var bonus: Int?
  /// The narrator's view of how the player
  /// played the turn (since 0.8.0), from
  /// `plays`; `nil`: nothing to add.
  var play: Int?
  /// What it found, if it was a search
  /// (since 0.13.0); `target` is then how
  /// hard it was to do unnoticed.
  var search: Sweep?
  /// What it drew, if it was for a game
  /// (since 0.17.0); `result` is then the
  /// character's number, with no target.
  var game: Draw?
  /// What broke of what was shot or thrown
  /// with it (since 0.19.0).
  var broke: Stack?

  /// The die with all that's added.
  var total: Int {
    result + (bonus ?? 0) + (play ?? 0)
  }

  /// Whether it came off. An open search
  /// always does: what it finds is another
  /// matter.
  var passed: Bool {
    if let game {
      return game.winner(against: result)
        == .hero
    }
    return search?.isOpen == true
      || total >= target
  }

  /// Whether it came to anything.
  var worked: Bool {
    guard let search else {
      return passed
    }
    return passed && search.sprung == nil
      && !search.things.isEmpty
  }

  /// What was tried, and who by if it
  /// wasn't the character, e.g. "Mira ·
  /// Leap the gap".
  var title: String {
    who.map {
      String(localized: "\($0) · \(label)")
    } ?? label
  }

  /// The die, or the whole sum if anything
  /// was added, e.g. "9 + 4 (Nimble) = 13".
  var sum: String {
    let die = "\(result)"
    var parts = die
    if let strength, let bonus {
      parts = Self.adding(
        bonus, strength, to: parts
      )
    }
    if let play {
      parts = Self.adding(
        play,
        String(localized: "your play"),
        to: parts
      )
    }
    return parts == die ? die : String(
      localized: "\(parts) = \(total)"
    )
  }

  /// `sum` with `amount` for `cause` after
  /// it, if there's any.
  static func adding(
    _ amount: Int,
    _ cause: String,
    to sum: String
  ) -> String {
    guard amount != 0 else {
      return sum
    }
    let size = abs(amount)
    return amount > 0
      ? String(localized: """
        \(sum) + \(size) (\(cause))
        """)
      : String(localized: """
        \(sum) − \(size) (\(cause))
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
    if let game {
      return told(game)
    }
    if passed, let search {
      return told(search)
    }
    return passed
      ? String(localized: """
        \(title): rolled \(sum), needed \
        \(target): success
        """)
      : String(localized: """
        \(title): rolled \(sum), needed \
        \(target): failure
        """)
  }
}

extension Roll {
  /// E.g. "Broken: Arrow ×2".
  var loss: String? {
    broke.map { stack in
      String(
        localized: "Broken: \(stack.told)"
      )
    }
  }

  /// What the narrator is told of it.
  var report: String {
    [summary, loss].compactMap(\.self)
      .joined(separator: ". ")
  }
}

/// A roll for the dice history.
struct RollRow: Identifiable, Equatable {
  let turn: Int
  let roll: Roll

  /// One person rolls once for an action.
  /// Each part has its own place, not all
  /// joined into text: an action can be
  /// called anything, a companion's name
  /// included.
  var id: [String?] {
    ["\(turn)", roll.action, roll.who]
  }

  /// E.g. "Turn 1: Pick the lock".
  var title: String {
    let label = roll.title
    return String(
      localized: "Turn \(turn): \(label)"
    )
  }

  /// The roll's card, by that title.
  var card: Card {
    var named = roll.card
    named.title = title
    return named
  }
}

/// A roll the narrator asks for: one thing,
/// as hard for everyone (`target`), and a
/// die for each who tries it. `cost` is
/// what the action takes whatever the
/// rolls (an arrow once it's fired): staged
/// before rolling, and fixed once it's
/// rolled. `play` is the narrator's view of
/// how the player plays the turn; the
/// turn's first holds for all of it.
struct Request: Equatable, Sendable {
  /// One person's try: who (`nil`: the
  /// character), what they attempt, and
  /// the skill of theirs it leans on.
  struct Try: Equatable, Sendable {
    var who: String?
    let label: String
    var strength: String?
  }

  /// The most who roll at once: the
  /// character and a full party.
  static let most = Companion.most + 1

  let action: String
  let target: Int
  let tries: [Try]
  var play = 0
  var cost: [Effect] = []
  /// Where what's shot or thrown with it
  /// comes down (since 0.19.0).
  var landing: Landing?
}

extension Request {
  /// A roll for the character alone.
  init(
    action: String,
    label: String,
    target: Int,
    strength: String? = nil,
    cost: [Effect] = []
  ) {
    self.init(
      action: action,
      target: target,
      tries: [
        Try(
          label: label, strength: strength
        ),
      ],
      cost: cost
    )
  }
}

extension Save {
  /// Who tries `attempt`, as the party
  /// knows them, and the skill it leans
  /// on; throws `Refused` if that skill
  /// isn't on their sheet, so no one rolls
  /// without a strength they were due.
  func backing(
    _ attempt: Request.Try
  ) throws -> (who: String?, skill: Trait?) {
    let who = attempt.who.map { name in
      person(name)?.name ?? name
    }
    guard let name = attempt.strength else {
      return (who: who, skill: nil)
    }
    let skill = skills(of: who).named(name)
    guard let skill else {
      throw Refused(
        unbacked: name, for: who
      )
    }
    return (
      who: who,
      skill: who == nil
        ? weighed(skill) : skill
    )
  }
}

extension Refused {
  /// A roll that leans on `skill`, which
  /// isn't on the sheet of `who`.
  init(
    unbacked skill: String,
    for who: String?
  ) {
    cause = LedgerError.missing(skill)
    let name = who ?? "the character"
    note = """
      `roll`: \(name) has no skill \
      \(skill) on the sheet (leave `who` \
      out for the character, and \
      `strength` out if no skill fits); \
      nothing was rolled
      """
  }
}
