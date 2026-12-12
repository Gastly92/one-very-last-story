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

  /// What happens with this roll (`nil`
  /// when there was no check).
  func outcome(_ roll: Int?) -> Outcome {
    guard let check, let roll,
      roll < check.target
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
/// fails.
struct Check {
  let target: Int
  let fail: Outcome
}

/// What an option leads to: the text, the
/// changes to the character, and the next
/// scene.
struct Outcome {
  let text: String
  var effects: [Effect] = []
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
    beat(index).options.map(\.label)
  }

  /// The narrator's next step: roll for the
  /// option the player picked, stage its
  /// changes, then finish.
  static func step(
    _ context: TurnContext
  ) -> Step {
    let here = context.save.scene
    let message = context.message
    guard let option = beat(here).options
      .first(where: { $0.matches(message) })
    else { return .finish(stuck(here)) }
    var result: Int?
    if let check = option.check {
      guard let roll = context.pending.roll(
        for: option.id
      ) else {
        return .roll(
          Request(
            action: option.id,
            label: option.label,
            target: check.target
          )
        )
      }
      result = roll.result
    }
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
    return .finish(ending(outcome))
  }

  /// A 0.2.0 turn as a finished turn, if the
  /// story still has its option.
  static func entry(
    for turn: Turn,
    id: String
  ) -> Entry? {
    let options = beat(turn.scene).options
    guard options.indices.contains(
      turn.choice
    ) else { return nil }
    let option = options[turn.choice]
    let outcome = option.outcome(turn.roll)
    var rolls: [Roll] = []
    if let check = option.check,
      let result = turn.roll {
      rolls = [
        Roll(
          action: option.id,
          label: option.label,
          target: check.target,
          result: result
        ),
      ]
    }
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
      scene: next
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

  /// For an option the character can't
  /// afford.
  private static func unable(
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

  private static var beats: [Beat] {
    [tower, stranger, end]
  }
}
