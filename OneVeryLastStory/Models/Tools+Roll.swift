/// `roll`'s arguments.
struct RollCall: Codable {
  /// One person's try, as `roll` lists it.
  struct Entry: Codable {
    var who: String?
    let label: String
    var strength: String?
  }

  /// What's shot or thrown, for `roll`.
  struct Shot: Codable {
    /// What `sturdy` says for a thing that
    /// doesn't break.
    static let yes = "yes"

    let item: String
    var target: String?
    var past: String?
    var sturdy: String?

    /// Where it lands; `nil` if it's blank
    /// (a model fills it in).
    var landing: Landing? {
      item.said.map {
        Landing(
          item: $0,
          target: target?.filled(
            Companion.nameLength
          ),
          past: past?.filled(
            Companion.nameLength
          ),
          isSturdy: sturdy == Self.yes
        )
      }
    }

    init(_ landing: Landing) {
      item = landing.item
      target = landing.target
      past = landing.past
      sturdy = landing.isSturdy
        ? Self.yes : nil
    }
  }

  let action: String
  let target: Int
  let tries: [Entry]
  var play: Int?
  var cost: [ToolEffect]?
  var shot: Shot?

  init(_ request: Request) {
    action = request.action
    target = request.target
    tries = request.tries.map {
      Entry(
        who: $0.who,
        label: $0.label,
        strength: $0.strength
      )
    }
    play = request.play
    cost = request.cost.map(
      ToolEffect.init
    )
    shot = request.landing.map(Shot.init)
  }

  /// The roll, or `ToolError.invalid` if
  /// no one tries, too many do, or one
  /// person does twice. Blank names (a
  /// model fills them in) are none.
  func request() throws -> Request {
    let asked = tries.map {
      Request.Try(
        who: $0.who?.filled(
          Companion.nameLength
        ),
        label: $0.label,
        strength: $0.strength?.filled(
          Trait.nameLength
        )
      )
    }
    let names = asked.map {
      $0.who?.lowercased()
    }
    guard
      (1...Request.most)
        .contains(asked.count),
      Set(names).count == names.count
    else {
      throw ToolError.invalid(
        Tools.Name.roll.rawValue
      )
    }
    return Request(
      action: action,
      target: target,
      tries: asked,
      play: (play ?? 0).held(
        to: Roll.plays
      ),
      cost: try (cost ?? []).map {
        try $0.effect()
      },
      landing: shot?.landing
    )
  }
}

extension String {
  /// Trimmed and cut to `length`; `nil` if
  /// blank.
  func filled(_ length: Int) -> String? {
    let text = cut(to: length)
    return text.isEmpty ? nil : text
  }
}
