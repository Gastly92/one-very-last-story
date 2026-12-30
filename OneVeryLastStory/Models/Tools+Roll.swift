/// `roll`'s arguments.
struct RollCall: Codable {
  /// One person's try, as `roll` lists it.
  struct Entry: Codable {
    var who: String?
    let label: String
    var strength: String?
  }

  let action: String
  let target: Int
  let tries: [Entry]
  var play: Int?
  var cost: [ToolEffect]?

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
      }
    )
  }
}

private extension String {
  /// Trimmed and cut to `length`; `nil` if
  /// blank.
  func filled(_ length: Int) -> String? {
    let text = cut(to: length)
    return text.isEmpty ? nil : text
  }
}
