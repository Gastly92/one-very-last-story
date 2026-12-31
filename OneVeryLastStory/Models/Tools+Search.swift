/// `search`'s arguments.
struct SearchCall: Codable {
  private enum CodingKeys: String,
    CodingKey {
    case action, label, who, strength
    case target, amount, play
    case whose = "of"
  }

  let action: String
  let whose: String
  let label: String
  var who: String?
  var strength: String?
  var target: Int?
  var amount: Int?
  var play: Int?

  init(_ frisk: Frisk) {
    action = frisk.action
    whose = frisk.who
    label = frisk.attempt.label
    who = frisk.attempt.who
    strength = frisk.attempt.strength
    target = frisk.target
    amount = frisk.members
    play = frisk.play
  }

  /// The search, or `ToolError.invalid` if
  /// it doesn't say of whom. A `target` no
  /// die can miss is none (a model fills it
  /// in).
  func frisk() throws -> Frisk {
    guard let owner = whose.filled(
      Companion.nameLength
    ) else {
      throw ToolError.invalid(
        Tools.Name.search.rawValue
      )
    }
    return Frisk(
      action: action,
      who: owner,
      attempt: Request.Try(
        who: who?.filled(
          Companion.nameLength
        ),
        label: label,
        strength: strength?.filled(
          Trait.nameLength
        )
      ),
      target: target.flatMap {
        $0 > 1 ? $0 : nil
      },
      members: amount ?? 1,
      play: (play ?? 0).held(to: Roll.plays)
    )
  }
}

/// One thing on a sheet as the Keeper gives
/// it, with how well it's hidden, if it is.
struct ToolThing: Decodable {
  private enum CodingKeys: String,
    CodingKey {
    case hidden, one
  }

  let stack: Stack
  /// The thing, if it's hidden.
  let secret: Secret?

  init(from decoder: any Decoder) throws {
    let thing = try Stack(from: decoder).tidy
    stack = thing
    let keys = try decoder.container(
      keyedBy: CodingKeys.self
    )
    let target: Int? = try keys.maybe(
      .hidden
    )
    let isOne = try keys.maybe(.one) ?? false
    // A model fills in 0 for what isn't.
    secret = target.flatMap {
      $0 < 1 ? nil : Secret(
        stack: thing,
        target: $0.held(to: Secret.bounds),
        holder: isOne ? 0 : nil
      )
    }
  }
}
