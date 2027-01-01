/// The scripted sample's places: what its
/// Keeper makes.
extension Sample {
  /// The spot with the coins under it.
  static var ashes: String {
    String(localized: "The hearth")
  }

  /// The way up.
  static var stair: String {
    String(
      localized: "Stairs into the dark"
    )
  }

  /// The foot of the tower, or its top for
  /// anywhere else.
  static func places(
    _ site: Site
  ) -> [Made] {
    switch site.need {
    case .here:
      [Made(place: foot)]
    case .filling(let place):
      [Made(place: place)]
    case .beyond(let exits):
      exits.map {
        Made(place: top, sign: $0.sign)
      }
    case .toward:
      [Made(place: top)]
    }
  }

  private static var foot: Place {
    var hearth = Companion(
      name: ashes, items: []
    )
    hearth.note = String(
      localized: "Cold ashes, stirred once."
    )
    hearth.secrets = [
      Secret(
        stack: Stack(.gold, count: 2),
        target: 5
      ),
    ]
    var chest = Companion(
      name: String(
        localized: "The iron chest"
      ),
      items: []
    )
    chest.layers = [
      Layer(String(localized: "Lock"), 4),
    ]
    return Place(
      name: title,
      look: String(localized: """
        An old watchtower’s round room, \
        rain on the roof.
        """),
      spots: [hearth, chest],
      exits: [Exit(sign: stair)]
    )
  }

  /// What's going on, for whoever asks.
  static func quest(_ save: Save) -> Quest {
    var made = Quest(
      name: String(
        localized: "The bell in the tower"
      ),
      truth: String(localized: """
        The wind rings it, through a broken \
        shutter.
        """)
    )
    made.hook = String(localized: """
      People on the road ask who rings the \
      bell at night.
      """)
    made.site = Quest.Site(
      place: top.name,
      minutes: 1,
      origin: save.world.whereabouts
    )
    return made
  }

  /// What its Joker does, wherever they are.
  static var prank: Prank {
    Prank(
      act: .event,
      notice: String(localized: """
        Somewhere above, a bell rings once.
        """)
    )
  }

  static var top: Place {
    Place(
      name: String(
        localized: "The top room"
      ),
      look: String(localized: """
        A small room under the roof, lit by \
        one candle.
        """)
    )
  }
}
