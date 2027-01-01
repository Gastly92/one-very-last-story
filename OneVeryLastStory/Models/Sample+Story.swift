import Foundation

/// The sample's scenes and what each option
/// does.
extension Sample {
  static var tower: Beat {
    Beat(
      text: String(localized: """
        Rain drums on the roof of an old \
        watchtower. By the cold hearth \
        sits an iron chest, and stairs \
        climb into the dark.
        """),
      options: [lock, stairs, hearth, rest]
    )
  }

  static var stranger: Beat {
    Beat(
      text: String(localized: """
        At the top, a stranger sits by a \
        candle. “Stay,” they say. “Let me \
        tell you one very last story.”
        """),
      options: [
        listen, dagger, offer, leave, rob,
        straws,
      ]
    )
  }

  static var end: Beat {
    Beat(
      text: String(localized: """
        The tower is quiet. Only the rain \
        is left.
        """)
    )
  }

  private static var lock: Option {
    Option(
      id: "lock",
      label: String(
        localized: "Pick the chest’s lock"
      ),
      words: [
        "lock", "pick", "chest", "open",
      ],
      pass: Outcome(
        text: String(localized: """
          The lock clicks open. Inside are \
          five gold coins and a coil of \
          rope. You take them and climb the \
          stairs.
          """),
        effects: [
          .coins(5),
          .add(
            item: Gear.rope.rawValue,
            count: 1
          ),
        ],
        next: 1
      ),
      check: Check(
        target: 10,
        strength: "Lockpicking",
        fail: Outcome(
          text: String(localized: """
            A lockpick snaps and the chest \
            stays shut. You give up and \
            climb the stairs.
            """),
          effects: [
            .use(
              item: Gear.lockpicks.rawValue,
              count: 1
            ),
          ],
          next: 1
        )
      )
    )
  }

  private static var stairs: Option {
    Option(
      id: "stairs",
      label: String(
        localized: "Climb the stairs"
      ),
      words: ["stair", "climb", "up"],
      pass: Outcome(
        text: String(localized: """
          You leave the chest and climb the \
          creaking stairs.
          """),
        next: 1
      )
    )
  }

  private static var hearth: Option {
    Option(
      id: "hearth",
      label: String(
        localized: "Search the hearth"
      ),
      words: [
        "search", "hearth", "ash", "look",
      ],
      pass: Outcome(
        text: String(localized: """
          Under the cold ashes you find two \
          gold coins. Then you climb the \
          stairs.
          """),
        effects: [
          .ally(
            ashes,
            .use(
              item: Gear.gold.rawValue,
              count: 2
            )
          ),
          .coins(2),
        ],
        next: 1
      ),
      check: Check(
        target: 0,
        fail: Outcome(
          text: String(localized: """
            There’s nothing but ash. You \
            wipe your hands and climb the \
            stairs.
            """),
          next: 1
        )
      ),
      spot: ashes
    )
  }

  private static var rest: Option {
    Option(
      id: "rest",
      label: String(
        localized: "Wait out the rain"
      ),
      words: [
        "wait", "rest", "rain", "sleep",
      ],
      pass: Outcome(
        text: String(localized: """
          You doze by the hearth until the \
          rain eases, then climb the stairs.
          """),
        next: 1
      )
    )
  }

  private static var listen: Option {
    Option(
      id: "listen",
      label: String(
        localized: "Listen to the story"
      ),
      words: [
        "listen", "story", "stay", "sit",
      ],
      pass: Outcome(
        text: String(localized: """
          They tell of a lantern that never \
          goes out. When you look up, they \
          are gone, and three gold coins \
          glint on their chair.
          """),
        effects: [.coins(3)],
        next: 2
      )
    )
  }

  private static var dagger: Option {
    Option(
      id: "dagger",
      label: String(
        localized: "Draw your dagger"
      ),
      words: [
        "dagger", "draw", "attack", "fight",
      ],
      pass: Outcome(
        text: String(localized: """
          The stranger laughs, blows out \
          the candle, and is gone.
          """),
        strikes: [
          Blow(
            what: String(
              localized: "your dagger"
            ),
            die: Dice.sizes[0],
            who: String(
              localized: "The stranger"
            )
          ),
        ],
        next: 2
      ),
      check: Check(
        target: 12,
        fail: Outcome(
          text: String(localized: """
            You lunge, slip on the top step \
            and fall hard. When you get up, \
            the stranger is gone.
            """),
          blow: Blow(
            what: String(
              localized: "the top step"
            ),
            die: Dice.sizes[0]
          ),
          next: 2
        )
      )
    )
  }

  private static var offer: Option {
    Option(
      id: "offer",
      label: String(
        localized: "Offer them a gold coin"
      ),
      words: [
        "offer", "coin", "pay", "give",
      ],
      pass: Outcome(
        text: String(localized: """
          They bite the coin, smile, and \
          press a lucky charm into your \
          hand. Then they are gone.
          """),
        effects: [
          .pay(1),
          .add(
            item: Gear.charm.rawValue,
            count: 1
          ),
        ],
        next: 2
      )
    )
  }

  /// What the stranger keeps up a sleeve.
  static var button: Secret {
    Secret(
      stack: Stack(
        item: String(
          localized: "silver button"
        ),
        count: 1
      ),
      target: 14
    )
  }

  /// What going through the stranger's
  /// pockets is called.
  static var robbing: String {
    String(localized: "Pick their pocket")
  }

  private static var rob: Option {
    let who = String(
      localized: "The stranger"
    )
    let item = button.stack.item
    return Option(
      id: "rob",
      label: robbing,
      words: [
        "steal", "rob", "pocket", "sleeve",
      ],
      pass: Outcome(
        text: String(localized: """
          Your fingers close on a silver \
          button. The stranger yawns, says \
          good night, and is gone.
          """),
        effects: [
          .ally(
            who, .use(item: item, count: 1)
          ),
          .add(item: item, count: 1),
        ],
        next: 2
      ),
      check: Check(
        target: 10,
        fail: Outcome(
          text: String(localized: """
            You come away with nothing. \
            The stranger smiles as if they \
            knew, and is gone.
            """),
          next: 2
        )
      ),
      search: who
    )
  }

  private static var leave: Option {
    Option(
      id: "leave",
      label: String(
        localized: "Leave the tower"
      ),
      words: ["leave", "exit", "depart"],
      pass: Outcome(
        text: String(localized: """
          You step back out into the rain \
          and leave the stranger to their \
          candle.
          """),
        next: 2
      )
    )
  }
}

private extension Effect {
  /// `count` gold coins found.
  static func coins(_ count: Int) -> Self {
    .add(
      item: Gear.gold.rawValue,
      count: count
    )
  }

  /// `count` gold coins paid.
  static func pay(_ count: Int) -> Self {
    .use(
      item: Gear.gold.rawValue,
      count: count
    )
  }
}
