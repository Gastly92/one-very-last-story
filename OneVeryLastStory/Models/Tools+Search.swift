/// `search`'s arguments.
struct SearchCall: Codable {
  private enum CodingKeys: String,
    CodingKey {
    case action, label, who, strength
    case target, amount, play, spot
    case whose = "of"
  }

  let action: String
  var whose: String?
  var spot: String?
  let label: String
  var who: String?
  var strength: String?
  var target: Int?
  var amount: Int?
  var play: Int?

  init(_ frisk: Frisk) {
    action = frisk.action
    whose = frisk.isSpot ? nil : frisk.who
    spot = frisk.isSpot ? frisk.who : nil
    label = frisk.attempt.label
    who = frisk.attempt.who
    strength = frisk.attempt.strength
    target = frisk.target
    amount = frisk.members
    play = frisk.play
  }

  /// The search, or `ToolError.invalid` if
  /// it doesn't say of whom or what. A
  /// `target` no die can miss is none (a
  /// model fills it in).
  func frisk() throws -> Frisk {
    let place = spot?.filled(
      Companion.nameLength
    )
    guard let owner = place ?? whose?.filled(
      Companion.nameLength
    ) else {
      throw ToolError.invalid(
        Tools.Name.search.rawValue
      )
    }
    return Frisk(
      action: action,
      who: owner,
      isSpot: place != nil,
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
    case hidden, one, trap, die, sign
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
    // It fills in `die` for a loaf of bread
    // too, so only what it calls a trap is.
    let isTrap = try keys.maybe(.trap)
      ?? false
    let die: Int? = try keys.maybe(.die)
    let sign: String? = try keys.maybe(.sign)
    let isOne = try keys.maybe(.one) ?? false
    // A model fills in 0 for what isn't.
    secret = target.flatMap {
      $0 < 1 ? nil : Secret(
        stack: thing,
        target: $0.held(to: Secret.bounds),
        holder: isOne ? 0 : nil,
        die: isTrap ? Dice.size(die) : nil,
        sign: sign?.filled(Detail.noteLength)
      )
    }
  }
}
