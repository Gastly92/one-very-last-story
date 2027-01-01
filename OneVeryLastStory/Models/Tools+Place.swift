/// `travel`'s arguments.
struct GoCall: Codable {
  private enum CodingKeys: String,
    CodingKey {
    case action
    case goal = "to"
    case pace
  }

  /// The fastest anyone goes: a rocket.
  static let paces = 1...1000

  let action: String
  let goal: String
  var pace: Int?

  init(_ trip: Trip) {
    action = trip.action
    goal = trip.goal
    pace = trip.pace > 1 ? trip.pace : nil
  }

  /// The way they go, or
  /// `ToolError.invalid` if it doesn't say
  /// where.
  func trip() throws -> Trip {
    guard let place = goal.filled(
      Exit.length
    ) else {
      throw ToolError.invalid(
        Tools.Name.travel.rawValue
      )
    }
    return Trip(
      action: action,
      goal: place,
      pace: (pace ?? 1).held(to: Self.paces)
    )
  }
}

/// A place as the Keeper gives it (`lay`),
/// held to the app's bounds: what doesn't
/// fit is left out.
struct ToolPlace: Decodable {
  struct Way: Decodable {
    let sign: String
    var minutes: Int?
  }

  struct Folk: Decodable {
    let name: String
    var count: Int?
    var note: String?
  }

  let name: String
  let look: String
  var exit: String?
  var instead: String?
  var minutes: Int?
  var spots: [ToolSpot]?
  var exits: [Way]?
  var people: [Folk]?

  /// The place, or `nil` with no name.
  var made: Made? {
    guard let short = name.filled(
      Companion.nameLength
    ) else { return nil }
    var place = Place(
      name: short,
      look: look.cut(to: Place.lookLength)
    )
    place.away = minutes?.held(
      to: 0...Exit.longest
    )
    place.spots = (spots ?? [])
      .compactMap(\.sheet)
      .distinct(by: \.key)
    place.exits = (exits ?? [])
      .compactMap(\.exit)
      .distinct(by: \.sign.folded)
    place.folk = (people ?? []).map {
      Newcomer(
        name: $0.name,
        count: $0.count ?? 1,
        note: $0.note ?? ""
      )
    }
    .distinct(by: \.name.folded)
    return Made(
      place: place,
      sign: exit?.filled(Exit.length),
      instead: instead?.filled(
        Companion.nameLength
      )
    )
  }
}

/// A spot of a place, as the Keeper gives
/// it.
struct ToolSpot: Decodable {
  let name: String
  var note: String?
  var layers: [Opening.Reserve]?
  var items: [ToolThing]?

  /// Its sheet: what's in the way as layers,
  /// if anything is. `nil` with no name.
  var sheet: Companion? {
    var made = Nook(
      name: name, note: note ?? ""
    )
    .sheet
    let body = ToolSheet(
      name: name,
      layers: layers ?? [],
      items: items
    )
    .sheet
    made?.layers = body.layers
    made?.items = body.items
    made?.secrets = body.secrets
    return made
  }
}

private extension ToolPlace.Way {
  /// The exit, or `nil` if it doesn't say
  /// what it looks like.
  var exit: Exit? {
    sign.filled(Exit.length).map {
      Exit(
        sign: $0,
        minutes: (minutes ?? 1).held(
          to: 0...Exit.longest
        )
      )
    }
  }
}

private extension Array {
  /// The first `Place.most` of them, no two
  /// with the same `key`.
  func distinct(
    by key: (Element) -> String
  ) -> Self {
    var seen: Set<String> = []
    return Array(
      filter {
        seen.insert(key($0)).inserted
      }
      .prefix(Place.most)
    )
  }
}
