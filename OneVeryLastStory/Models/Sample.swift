import Foundation

/// A scene: what's happening, and what the
/// player can do. No options ends the story.
struct Beat {
  let text: String
  var options: [Option] = []
}

/// Something the player can do in a scene,
/// with a d20 check if it can fail.
struct Option {
  let id: String
  let label: String
  /// Word starts in a typed turn that pick
  /// this option. English only; the label
  /// itself works in any language.
  let words: [String]
  let pass: Outcome
  var check: Check?
  /// Whose things it goes through, if it's a
  /// search. It isn't among the suggestions.
  var search: String?
  /// The spot it goes through.
  var spot: String?
  /// What it's played for, if it's a game.
  /// It isn't among the suggestions either.
  var game: Table?

  /// What happens with this roll (`nil`
  /// when there was no check).
  func outcome(_ roll: Roll?) -> Outcome {
    guard let check, let roll,
      !roll.worked
    else { return pass }
    return check.fail
  }

  /// Whether a typed turn picks this option.
  func matches(_ message: String) -> Bool {
    let typed = message.lowercased()
    guard typed != label.lowercased() else {
      return true
    }
    let found = typed.split {
      !$0.isLetter
    }
    return found.contains { word in
      words.contains { word.hasPrefix($0) }
    }
  }
}

/// A roll to beat: a d20 under `target`
/// fails, with the number of the skill
/// `strength` added if the character has
/// it.
struct Check {
  let target: Int
  var strength: String?
  let fail: Outcome
}

/// What an option leads to: the text, the
/// changes to the character, the harm it
/// ends on, and the next scene.
struct Outcome {
  let text: String
  var effects: [Effect] = []
  /// The harm it ends on, if any.
  var blow: Blow?
  /// The harm it ends on for others.
  var strikes: [Blow]?
  let next: Int
}

/// The scripted sample adventure: it stands
/// in for the AI game master, so it can be
/// played with no account or internet. It
/// follows its options; other turns get a
/// nudge back to them.
enum Sample {
  /// The action its options' changes are
  /// staged under.
  private static let outcomeAction =
    "outcome"

  static var title: String {
    String(localized: "The Watchtower")
  }

  /// Scene `index`, or the last scene if
  /// there's none with that number.
  static func beat(_ index: Int) -> Beat {
    let all = beats
    let last = all.count - 1
    return all[min(max(index, 0), last)]
  }

  /// What scene `index` suggests.
  static func labels(
    _ index: Int
  ) -> [String] {
    beat(index).options
      .filter {
        $0.search == nil && $0.game == nil
      }
      .map(\.label)
  }

  /// The narrator's next step: roll for the
  /// option the player picked, stage its
  /// changes, then finish.
  static func step(
    _ context: TurnContext
  ) -> Step {
    let here = context.save.scene
    let message = context.message
    guard context.save.lives.opening
      != message
    else {
      return .finish(taken(here))
    }
    guard let option = beat(here).options
      .first(where: { $0.matches(message) })
    else { return .finish(stuck(here)) }
    if let first = opening(
      option, context
    ) {
      return first
    }
    let result = rolled(option, context)
    let outcome = option.outcome(result)
    let effects = outcome.effects
    let staged = context.pending.isStaged(
      outcomeAction
    )
    if !effects.isEmpty, !staged {
      let able = try? context.staged
        .applying(effects)
      guard able != nil else {
        return .finish(unable(here))
      }
      return .stage(
        action: outcomeAction,
        effects: effects
      )
    }
    if here == 0, outcome.next == 1,
      !context.pending.effects.contains(
        where: \.isGoing
      ) {
      return .travel(
        Trip(action: "climb", goal: stair)
      )
    }
    return .finish(ending(outcome))
  }

  /// What `option` takes before it comes to
  /// anything, if it does: its roll, or its
  /// game.
  private static func opening(
    _ option: Option,
    _ context: TurnContext
  ) -> Step? {
    guard let check = option.check,
      rolled(option, context) == nil
    else { return nil }
    if let table = option.game {
      return bidding(
        table, option.id, context
      )
    }
    return asking(
      option, check, context.staged
    )
  }

  /// The roll `option` took, if it did.
  private static func rolled(
    _ option: Option,
    _ context: TurnContext
  ) -> Roll? {
    let bid = Bid(
      action: option.id, move: .settle(nil)
    )
    return context.pending.roll(
      for: option.game == nil
        ? option.id : bid.key
    )
  }

  /// The roll `option` takes, or the search
  /// it is.
  private static func asking(
    _ option: Option,
    _ check: Check,
    _ sheet: Save
  ) -> Step {
    if let who = option.spot
      ?? option.search {
      let isSpot = option.spot != nil
      return .search(
        Frisk(
          action: option.id,
          who: who,
          isSpot: isSpot,
          attempt: Request.Try(
            label: option.label
          ),
          target: isSpot ? nil : check.target
        )
      )
    }
    return .roll(
      Request(
        action: option.id,
        label: option.label,
        target: check.target,
        strength: check.strength.flatMap {
          sheet.traits.named($0)?.name
        }
      )
    )
  }

  /// A 0.2.0 turn as a finished turn, if the
  /// story still has its option. Its roll
  /// leans on `skill`, if given.
  static func entry(
    for turn: Turn,
    id: String,
    leaning skill: Trait? = nil
  ) -> Entry? {
    let options = beat(turn.scene).options
    guard options.indices.contains(
      turn.choice
    ) else { return nil }
    let option = options[turn.choice]
    var rolls: [Roll] = []
    if let check = option.check,
      let result = turn.roll {
      rolls = [
        Roll(
          action: option.id,
          label: option.label,
          target: check.target,
          result: result,
          strength: skill?.name,
          bonus: skill?.bonus
        ),
      ]
    }
    let outcome = option.outcome(
      rolls.first
    )
    return Entry(
      id: id,
      message: option.label,
      rolls: rolls,
      text: ending(outcome).text,
      effects: outcome.effects
    )
  }

  private static func ending(
    _ outcome: Outcome
  ) -> Ending {
    let next = outcome.next
    return Ending(
      text: [outcome.text, beat(next).text],
      suggestions: labels(next),
      scene: next,
      blow: outcome.blow,
      strikes: outcome.strikes
    )
  }

  /// For a turn the sample doesn't follow.
  private static func stuck(
    _ here: Int
  ) -> Ending {
    Ending(
      text: [
        String(localized: """
          Nothing comes of that. This \
          scripted sample only follows its \
          suggestions, so try one of those.
          """),
      ],
      suggestions: labels(here),
      scene: here
    )
  }

  /// For the turn someone else starts with,
  /// after a death.
  private static func taken(
    _ here: Int
  ) -> Ending {
    Ending(
      text: [
        String(localized: """
          It’s quiet for a while. Then the \
          story goes on, and it’s yours.
          """),
        beat(here).text,
      ],
      suggestions: labels(here),
      scene: here
    )
  }

  /// For an option the character can't
  /// afford.
  static func unable(
    _ here: Int
  ) -> Ending {
    Ending(
      text: [
        String(localized: """
          You don’t have what that takes.
          """),
      ],
      suggestions: labels(here),
      scene: here
    )
  }

  static var beats: [Beat] {
    [tower, stranger, end]
  }
}
